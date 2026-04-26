unified_mode true
resource_name :postgresql_role
provides :postgresql_role

property :username, String, name_property: true
property :roles, Array, default: []
property :login, [true, false], default: true
property :superuser, [true, false], default: false
property :replication, [true, false], default: false
property :createdb, [true, false], default: false

default_action :create

action :create do
  unless postgresql_cluster_alive && postgresql_cluster_is_master
    log "skip cluster not ready or replica"
    next
  end

  if !role_exists?(new_resource.username)
    converge_by("create role #{new_resource.username}") do
      postgresql_createuser(
        new_resource.username,
        roles: new_resource.roles,
        login: new_resource.login,
        superuser: new_resource.superuser,
        replication: new_resource.replication,
        createdb: new_resource.createdb
      )
    end
  end

  if !database_exists?(new_resource.username) && new_resource.createdb
    converge_by("create database for #{new_resource.username}") do
      create_database(
        new_resource.username,
        new_resource.username,
      )
    end
  end

  current = current_roles(new_resource.username)

  (new_resource.roles.to_set - current.to_set).each do |role|
    converge_by("grant #{role} to #{new_resource.username}") do
      grant_role(new_resource.username, role)
    end
  end

  (current.to_set - new_resource.roles.to_set).each do |role|
    converge_by("revoke #{role} from #{new_resource.username}") do
      revoke_role(new_resource.username, role)
    end
  end
end

action :delete do
  unless postgresql_cluster_alive && postgresql_cluster_is_master
    log "skip cluster not ready or replica"
    next
  end

  if role_exists?(new_resource.username)
    converge_by("drop role #{new_resource.username}") do
      drop_role(new_resource.username)
    end
  end
end
