# Helper module for dynamic PostgreSQL paths with postgresql_ prefix
module PostgresqlPaths
  # Returns the current PostgreSQL version from node attributes
  def postgresql_version
    node['postgresql']['version']
  end

  # Directories
  def postgresql_conf_directory
    "/etc/postgresql/#{postgresql_version}/main"
  end

  def postgresql_data_directory
    "/var/lib/postgresql/#{postgresql_version}/main"
  end

  # PID file
  def postgresql_external_pid_file
    "/var/run/postgresql/#{postgresql_version}-main.pid"
  end

  # Configuration files
  def postgresql_conf_file
    "#{postgresql_conf_directory}/postgresql.conf"
  end

  def postgresql_hba_file
    "#{postgresql_conf_directory}/pg_hba.conf"
  end

  def postgresql_ident_file
    "#{postgresql_conf_directory}/pg_ident.conf"
  end

  # SSL files
  def postgresql_ssl_cert_file
    "#{postgresql_conf_directory}/cert.pem"
  end

  def postgresql_ssl_key_file
    "#{postgresql_conf_directory}/key.pem"
  end

  def postgresql_ssl_ca_file
    "#{postgresql_conf_directory}/ca.pem"
  end

  # Replication SSL files
  def postgresql_replication_ssl_cert_file
    "#{postgresql_conf_directory}/replication-cert.pem"
  end

  def postgresql_replication_ssl_key_file
    "#{postgresql_conf_directory}/replication-key.pem"
  end
end

# Include module in recipes and resources
Chef::Recipe.include(PostgresqlPaths)
Chef::Resource.include(PostgresqlPaths)
