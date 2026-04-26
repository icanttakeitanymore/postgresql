cookbook_file '/etc/apt/keyrings/apt.postgresql.org.gpg' do
  source 'keyrings/apt.postgresql.org.gpg'
  owner 'root'
  group 'root'
  mode '0755'
  action :create
end

apt_repository 'pgdg' do
  uri 'https://apt.postgresql.org/pub/repos/apt/'
  components ['main']
  distribution "#{node['lsb']['codename']}-pgdg"
  signed_by '/etc/apt/keyrings/apt.postgresql.org.gpg'
  action :add
end

package_list = %w(
  postgresql-client
  postgresql-contrib
  postgresql
  postgresql-server-dev
).map { |pkgname| "#{pkgname}-#{node['postgresql']['version']}" }

package_list += %w(patroni python3-etcd pgxnclient libpq-dev barman-cli)
package_list.push("postgresql-#{node['postgresql']['version']}-cron")
if node['postgresql']['version'].to_i < 16
  package_list.push("postgresql-#{node['postgresql']['version']}-plpgsql-check")
end
package_list.push('libjson-perl')
package package_list

# Remove any unversioned PostgreSQL packages
# that may come from the default distro repository.
package 'postgresql-client' do
  action :remove
end

package 'postgresql' do
  action :remove
  only_if 'dpkg -l | grep -q "^ii  postgresql "'
end
