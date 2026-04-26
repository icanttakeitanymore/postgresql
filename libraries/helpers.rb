require 'json'
require 'mixlib/shellout'
require 'tempfile'

module Postgresql
  module Helper
    def postgresql_cluster_alive
      port = node['postgresql']['listen_port']
      cmd = Mixlib::ShellOut.new('pg_lsclusters  -j')
      cmd.run_command
      cmd.error!
      clusters = JSON.parse(cmd.stdout)

      clusters.each do |cluster|
        if cluster['port'].to_i == port.to_i
          if cluster['running'] == 1
            Chef::Log.info "\nThe cluster #{cluster['cluster']} on port #{port} is alive."
            return true
          else
            Chef::Log.info "\nThe cluster #{cluster['cluster']} on port #{port} is not alive."
            return false
          end
        end
      end

      raise "cluster with port #{port} not found"
    end

    def postgresql_cluster_is_master
      port = node['postgresql']['listen_port']
      cmd = Mixlib::ShellOut.new('pg_lsclusters  -j')
      cmd.run_command
      cmd.error!
      clusters = JSON.parse(cmd.stdout)

      clusters.each do |cluster|
        if cluster['port'].to_i == port.to_i
          if cluster['recovery'] == 1
            Chef::Log.info "\nThe cluster #{cluster['cluster']} on port #{port} is master."
            return false
          else
            Chef::Log.info "\nThe cluster #{cluster['cluster']} on port #{port} is not master."
            return true
          end
        end
      end
    end

    def psql_bin
      @psql_bin ||= begin
        cmd = Mixlib::ShellOut.new("pg_config --bindir")
        cmd.run_command
        cmd.error!

        File.join(cmd.stdout.strip, "psql")
      end
    end

    def postgresql_psql_execute(query)
      tempfile = Tempfile.new(['psql-', '.sql'], mode: 0o664)

      begin
        tempfile.write(query)
        tempfile.flush
        tempfile.rewind

        psql = Mixlib::ShellOut.new(
          psql_bin,
          "-v", "ON_ERROR_STOP=on",
          "-t",
          "-f", tempfile.path,
          environment: ssl_env
        )

        psql.run_command
        psql.error!

        psql.stdout
      ensure
        tempfile.close
        tempfile.unlink
      end
    end

    def postgresql_createuser(
      username,
      roles: [],
      login: true,
      superuser: false,
      replication: false,
      createdb: false
    )
      cmd = ["createuser", username]
      cmd << "-l" if login
      cmd << "-d" if createdb
      cmd << "-s" if superuser
      cmd << "--replication" if replication

      roles.each { |r| cmd += ["-g", r] }

      Mixlib::ShellOut.new(cmd, environment: ssl_env).run_command.error!
    end

    def ssl_env
      {
        "PGSSLMODE" => "verify-full",
        "PGSSLROOTCERT" => "/etc/patroni/ca.pem",
        "PGSSLCERT" => "/etc/patroni/cert.pem",
        "PGSSLKEY" => "/etc/patroni/key.pem",
        "PGHOST" => node[:fqdn],
        "PGUSER" => "patroni",
        "PGDATABASE" => "postgres",
      }
    end
  end
end

Chef::DSL::Recipe.include(Postgresql::Helper)
Chef::Resource.include(Postgresql::Helper)
