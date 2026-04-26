include_recipe 'postgresql::packages'
include_recipe 'postgresql::tls'
include_recipe 'postgresql::patroni'
include_recipe 'postgresql::hba'
