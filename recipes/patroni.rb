raise "please define overide['patroni']['scope'] as cluster name" unless node['patroni']['scope']

svc = 'patroni'

postgresql_parameters = {
  # Network
  'listen_addresses' => node['postgresql']['listen_addr'],
  'port' => node['postgresql']['listen_port'],
  'unix_socket_directories' => node['postgresql']['unix_socket_dir'],

  # Connections
  'max_connections' => node['postgresql']['max_connections'],
  'superuser_reserved_connections' => node['postgresql']['superuser_reserved_connections'],

  # Memory
  'shared_buffers' => node['postgresql']['shared_buffers'],
  'work_mem' => node['postgresql']['work_mem'],
  'temp_buffers' => node['postgresql']['temp_buffers'],
  'maintenance_work_mem' => node['postgresql']['maintenance_work_mem'],

  # Parallelism
  'max_worker_processes' => node['postgresql']['max_worker_processes'],

  # WAL / replication
  'wal_level' => node['postgresql']['wal_level'],
  'wal_buffers' => node['postgresql']['wal_buffers'],
  'wal_compression' => node['postgresql']['wal_compression'],
  'max_wal_senders' => node['postgresql']['max_wal_senders'],
  'max_replication_slots' => node['postgresql']['max_replication_slots'],
  'wal_keep_size' => node['postgresql']['wal_keep_size'],
  'wal_log_hints' => node['postgresql']['wal_log_hints'],
  'hot_standby' => node['postgresql']['hot_standby'],

  # Autovacuum
  'autovacuum' => node['postgresql']['autovacuum'],
  'autovacuum_max_workers' => node['postgresql']['autovacuum_max_workers'],

  # Observability
  'track_activity_query_size' => node['postgresql']['track_activity_query_size'],
  'track_functions' => node['postgresql']['track_functions'],

  # Time
  'timezone' => node['postgresql']['timezone'],
  'log_timezone' => node['postgresql']['log_timezone'],

  # Logging
  'log_destination' => node['postgresql']['log_destination'],
  'logging_collector' => node['postgresql']['logging_collector'],
  'log_directory' => node['postgresql']['log_directory'],
  'log_filename' => node['postgresql']['log_filename'],
  'log_rotation_age' => node['postgresql']['log_rotation_age'],
  'log_rotation_size' => node['postgresql']['log_rotation_size'],

  'log_min_messages' => node['postgresql']['log_min_messages'],
  'log_min_error_statement' => node['postgresql']['log_min_error_statement'],
  'log_statement' => node['postgresql']['log_statement'],
  'log_min_duration_statement' => node['postgresql']['log_min_duration_statement'],

  # Stability
  'fsync' => node['postgresql']['fsync'],
  'synchronous_commit' => node['postgresql']['synchronous_commit'],

  # Security / TLS
  'ssl' => node['postgresql']['ssl'],
  'ssl_min_protocol_version' => node['postgresql']['ssl_min_protocol_version'],

  # Replication safety knobs
  'sync_replication_slots' => node['postgresql']['sync_replication_slots'],
  'hot_standby_feedback' => node['postgresql']['hot_standby_feedback'],
}

bootstrap_parameters = node['postgresql']['bootstrap_parameters'] || postgresql_parameters

directory '/etc/patroni/' do
  mode '0770'
  owner 'postgres'
  group 'postgres'
end

template '/etc/patroni/patroni.yml' do
  source 'patroni.yml.erb'
  owner 'postgres'
  group 'postgres'
  mode '0644'
  variables(
    scope: node['patroni']['scope'],
    namespace: node['patroni']['namespace'],
    restapi_port: node['patroni']['restapi']['port'],
    postgres_port: node['patroni']['postgresql']['port'],
    ipaddress: node['ipaddress'],
    etcd_hosts: node['patroni']['etcd']['hosts'],
    etcd_protocol: node['patroni']['etcd']['protocol'],
    etcd_cacert: node['patroni']['etcd']['cacert'],
    etcd_cert: node['patroni']['etcd']['cert'],
    etcd_key: node['patroni']['etcd']['key'],
    data_directory: postgresql_data_directory,
    pg_version: postgresql_version,
    replication_username: node['postgresql']['replication']['rolname'],
    replication_ssl_cert_file: postgresql_replication_ssl_cert_file,
    replication_ssl_key_file: postgresql_replication_ssl_key_file,
    ssl_cert_file: postgresql_ssl_cert_file,
    ssl_key_file: postgresql_ssl_key_file,
    ssl_ca_file: postgresql_ssl_ca_file,
    external_pid_file: postgresql_external_pid_file,
    hba_file: postgresql_hba_file,
    ident_file: postgresql_ident_file,
    postgresql_parameters: postgresql_parameters,
    bootstrap_parameters: bootstrap_parameters
  )
  notifies :reload, "service[#{svc}]", :delayed
end

systemd_unit 'patroni.service' do
  content({
            Unit: {
              Description: 'patroni',
              After: ['syslog.target', 'network.target'],
            },
            Service: {
              Type: 'notify',
              User: 'postgres',
              Group: 'postgres',
              ExecStart: '/bin/patroni /etc/patroni/patroni.yml',
              ExecReload: '/bin/kill -s HUP $MAINPID',
              KillMode: 'process',
              Restart: 'on-failure',
            },
            Install: {
              WantedBy: ['multi-user.target'],
            },
          })

  action [:create, :enable, :start]
end

conf_path = postgresql_conf_file
base_conf_path = "/etc/postgresql/#{postgresql_version}/main/postgresql.base.conf"

file conf_path do
  action :delete
  only_if { ::File.exist?(conf_path) && !::File.symlink?(conf_path) }
end

link conf_path do
  to ::File.join(postgresql_data_directory, 'postgresql.conf')
  owner 'postgres'
  group 'postgres'
end

link base_conf_path do
  to ::File.join(postgresql_data_directory, 'postgresql.base.conf')
  owner 'postgres'
  group 'postgres'
end

service 'patroni' do
  action [:enable, :start]
end

service 'postgresql' do
  action [:disable, :stop]
  only_if { ::File.exist?('/lib/systemd/system/postgresql.service') || ::File.exist?('/etc/init.d/postgresql') }
end

file '/usr/local/bin/fetch_patroni_metrics.sh' do
  content <<~EOH
    #!/bin/bash
    CERT="/etc/patroni/cert.pem"
    KEY="/etc/patroni/key.pem"
    CA="/etc/patroni/ca.pem"
    OUTPUT="/var/lib/node_exporter/patroni.prom"

    curl -s --cert "$CERT" --key "$KEY" --cacert "$CA" https://localhost:8008/metrics > "$OUTPUT.tmp" && mv "$OUTPUT.tmp" "$OUTPUT"
  EOH
  owner 'root'
  group 'root'
  mode '0755'
end

cron 'fetch_patroni_metrics' do
  minute '*'
  user 'root'
  command '/usr/local/bin/fetch_patroni_metrics.sh'
end
