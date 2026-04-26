svc = node['postgresql']['systemd_unit_name']

bao_pki_cert 'patroni' do
  role node['postgresql']['pki']['role']
  cn 'patroni'
  mount node['postgresql']['pki']['mount']
  mode '0600'
  owner 'postgres'
  issuing_ca "/etc/patroni/ca.pem"
  certificate "/etc/patroni/cert.pem"
  private_key "/etc/patroni/key.pem"
  alt_names "#{node['fqdn']},#{node['postgresql']['main_hostname']},localhost"
  ip_sans "#{node['ipaddress']},127.0.0.1,#{node['postgresql']['vip_address']}"
  notifies :reload, "service[#{svc}]", :delayed
end

# PostgreSQL main SSL certificate from Vault
bao_pki_cert 'postgresql' do
  role node['postgresql']['pki']['role']
  issuing_ca postgresql_ssl_ca_file
  cn node['fqdn']
  alt_names "#{node['postgresql']['main_hostname']},localhost"
  ip_sans "#{node['ipaddress']},127.0.0.1,#{node['postgresql']['vip_address']}"
  mount node['postgresql']['pki']['mount']
  chain true
  mode '0600'
  owner 'postgres'
  certificate postgresql_ssl_cert_file
  private_key postgresql_ssl_key_file
  notifies :reload, "service[#{svc}]", :delayed
end

# PostgreSQL replication SSL certificate from Vault
bao_pki_cert 'postgresql-replication' do
  role node['postgresql']['pki']['role']
  cn node['postgresql']['replication']['rolname']
  mount node['postgresql']['pki']['mount']
  mode '0600'
  owner 'postgres'
  certificate postgresql_replication_ssl_cert_file
  private_key postgresql_replication_ssl_key_file
  notifies :reload, "service[#{svc}]", :delayed
end

# Ensure service resource exists for notifications
service svc do
  action [:nothing]
end
