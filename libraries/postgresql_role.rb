require 'json'
require 'mixlib/shellout'
require 'tempfile'

module PostgresqlRole
  module Helper
    def role_exists?(username)
      query = "SELECT rolname FROM pg_roles WHERE rolname='#{username}';"
      result = postgresql_psql_execute(query)
      !result.strip.empty?
    end

    def database_exists?(database)
      query = "SELECT 1 FROM pg_database WHERE datname='#{database}';"
      result = postgresql_psql_execute(query)
      !result.strip.empty?
    end

    def create_database(username, database)
      database = username if database.nil?
      query = "CREATE DATABASE #{database} OWNER #{username};"
      postgresql_psql_execute(query)
    end

    def current_roles(username)
      query = "SELECT b.rolname
      FROM pg_catalog.pg_auth_members m
      JOIN pg_catalog.pg_roles b ON (m.roleid = b.oid)
      WHERE m.member = '#{username}'::regrole ;"
      result = postgresql_psql_execute(query)
      Set.new(result.strip.split("\n").map { |str| str.strip })
    end

    def grant_role(username, role)
      query = "GRANT #{role} TO #{username};"
      postgresql_psql_execute(query)
    end

    def revoke_role(username, role)
      query = "REVOKE #{role} FROM #{username};"
      postgresql_psql_execute(query)
    end

    def drop_role(username)
      query = "DROP ROLE #{username};"
      postgresql_psql_execute(query)
    end
  end
end

Chef::DSL::Recipe.include(PostgresqlRole::Helper)
Chef::Resource.include(PostgresqlRole::Helper)
