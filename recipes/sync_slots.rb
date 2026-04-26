cookbook_file '/usr/local/bin/sync_slots.py' do
  source 'sync_slots.py'
  owner 'root'
  group 'root'
  mode '0755'
  action :create
  notifies :restart, 'service[sync_slots]', :delayed
end

systemd_unit 'sync_slots' do
  after ['network.target', 'patroni.service']
  type 'simple'
  user 'postgres'
  group 'postgres'
  exec_start '/usr/local/bin/sync_slots.py'
  killmode 'process'
  restart 'always'
  wanted_by ['multi-user.target']
  action :create
end

service 'sync_slots' do
  action [:enable, :start]
end
