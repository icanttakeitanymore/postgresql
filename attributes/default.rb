# PostgreSQL 18 minimal safe config for 4GB RAM

default['postgresql']['version'] = '18'

# Network
default['postgresql']['listen_addr'] = '0.0.0.0'
default['postgresql']['listen_port'] = 5432

# Auth / TLS
default['postgresql']['ssl'] = 'on'
default['postgresql']['ssl_min_protocol_version'] = 'TLSv1.3'

# Identity
default['postgresql']['user'] = 'postgres'
default['postgresql']['group'] = 'postgres'
default['postgresql']['unix_socket_dir'] = '/var/run/postgresql'

# Memory (safe for 4GB)
default['postgresql']['shared_buffers'] = '1GB'
default['postgresql']['work_mem'] = '8MB'
default['postgresql']['temp_buffers'] = '8MB'
default['postgresql']['maintenance_work_mem'] = '256MB'

# Connections
default['postgresql']['max_connections'] = 100
default['postgresql']['superuser_reserved_connections'] = 5

# Workers
default['postgresql']['max_worker_processes'] = 4
default['postgresql']['max_parallel_workers'] = 4
default['postgresql']['max_parallel_workers_per_gather'] = 2

# WAL / checkpoints (PG18-safe)
default['postgresql']['wal_level'] = 'replica'
default['postgresql']['wal_buffers'] = '-1'
default['postgresql']['wal_compression'] = 'on'

default['postgresql']['min_wal_size'] = '80MB'
default['postgresql']['max_wal_size'] = '1GB'
default['postgresql']['checkpoint_timeout'] = '10min'
default['postgresql']['checkpoint_completion_target'] = '0.9'

default['postgresql']['wal_keep_size'] = '5GB'

# Replication (minimal safe)
default['postgresql']['max_wal_senders'] = 10
default['postgresql']['max_replication_slots'] = 5
default['postgresql']['hot_standby'] = 'on'

# Autovacuum
default['postgresql']['autovacuum'] = 'on'
default['postgresql']['autovacuum_max_workers'] = 3
default['postgresql']['autovacuum_vacuum_cost_delay'] = '20ms'
default['postgresql']['autovacuum_vacuum_cost_limit'] = 100

# Logging (light)
default['postgresql']['logging_collector'] = 'on'
default['postgresql']['log_directory'] = '/var/log/postgresql'
default['postgresql']['log_filename'] = 'postgresql.log'
default['postgresql']['log_rotation_age'] = '1d'
default['postgresql']['log_rotation_size'] = '50MB'

default['postgresql']['logging_collector'] = 'on'
default['postgresql']['log_destination'] = 'stderr, jsonlog'
default['postgresql']['log_min_messages'] = 'warning'
default['postgresql']['log_min_error_statement'] = 'warning'
default['postgresql']['log_statement'] = 'ddl'
default['postgresql']['log_min_duration_statement'] = 1000
default['postgresql']['log_rotation_age'] = '1d'
default['postgresql']['log_rotation_size'] = '100MB'

# Performance tracking
default['postgresql']['track_activity_query_size'] = 20480
default['postgresql']['track_functions'] = 'none'

# Stability
default['postgresql']['fsync'] = 'on'
default['postgresql']['synchronous_commit'] = 'on'
default['postgresql']['authentication_timeout'] = '1min'

# Timezone
default['postgresql']['timezone'] = 'UTC'
default['postgresql']['log_timezone'] = 'UTC'

# Extensions preload (empty safe default)
default['postgresql']['shared_preload_libraries'] = []
default['postgresql']['session_preload_libraries'] = []

# Locks
default['postgresql']['max_locks_per_transaction'] = 128
default['postgresql']['max_pred_locks_per_transaction'] = 128

# Hot standby tuning
default['postgresql']['hot_standby_feedback'] = 'on'
default['postgresql']['wal_sender_timeout'] = '600s'
default['postgresql']['wal_receiver_timeout'] = '600s'

# JIT (disable for small box)
default['postgresql']['jit'] = 'off'

# Logical replication
default['postgresql']['wal_log_hints'] = 'on'
default['postgresql']['sync_replication_slots'] = 'on'

# Systemd / patroni integration
default['postgresql']['systemd_unit_name'] = 'patroni'

# Identity helpers
default['postgresql']['main_hostname'] = node['fqdn']
default['postgresql']['replication']['rolname'] = 'replication'
# PKI
default['postgresql']['pki'] = {
  'mount' => 'pki-pg',
  'role' => 'main',
}

# HBA (minimal secure local cluster config)
default['postgresql']['hba'] = {
  'default' => [
    'local   all             postgres                                peer',
    'hostssl replication     replication     0.0.0.0/0          cert clientcert=verify-full',
    'hostssl all             patroni         127.0.0.1/32          cert clientcert=verify-full',
    'hostssl all             all    127.0.0.1/32          cert clientcert=verify-full',
  ],
  # overriding this will prevent to strict hba rules, expected CN strictly matching to internal usernames.
  'override' => [
    'hostssl all all 0.0.0.0/0 cert clientcert=verify-full',
  ],
}

# Gems
default['postgresql']['gems'] = {
  'pg': '1.5.4',
  'net-ldap': '0.18.0',
  'pg-ldap-sync': '0.5.0',
}
