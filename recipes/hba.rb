svc = node['postgresql']['systemd_unit_name']

default_lines = node['postgresql']['hba']['default'] || []
override_lines = node['postgresql']['hba']['override'] || []
pg_hba_lines = (default_lines + override_lines).uniq

file postgresql_hba_file do
  content pg_hba_lines.join("\n") + "\n"
  owner node['postgresql']['user']
  group node['postgresql']['group']
  mode '0644'
  notifies :reload, "service[#{svc}]", :delayed
end

service svc do
  action [:nothing]
end
