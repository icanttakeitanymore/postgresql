# single scope, etcd wont be carring multtiple clusters
default['patroni']['scope'] = nil
default['patroni']['namespace'] = '/service/'

default['patroni']['restapi']['port'] = 8008
default['patroni']['postgresql']['port'] = 5432

default['patroni']['etcd']['hosts'] = nil # node['patroni']['nodes'].map { |n| "#{n}:2379" }
default['patroni']['etcd']['protocol'] = 'https'
default['patroni']['etcd']['cacert'] = '/etc/patroni/ca.pem'
default['patroni']['etcd']['cert'] = '/etc/patroni/cert.pem'
default['patroni']['etcd']['key'] = '/etc/patroni/key.pem'
default['patroni']['barman_api'] = nil
