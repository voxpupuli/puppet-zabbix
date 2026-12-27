# @summary This will install the zabbixapi gem.
#
# @param zabbix_version This is the zabbix version.
# @param puppetgem Provider for the zabbixapi gem package.
class zabbix::zabbixapi (
  $zabbix_version = $zabbix::params::zabbix_version,
  $puppetgem      = $zabbix::params::puppetgem,
) inherits zabbix::params {
  # The providers connect with ignore_version, so one gem version works for 7.0 and later.
  if versioncmp($zabbix_version, '7.0') < 0 {
    fail("Zabbix ${zabbix_version} is not supported!")
  }
  $zabbixapi_version = '7.0.0-beta2'

  $compile_packages = $facts['os']['family'] ? {
    'RedHat' => ['make', 'gcc-c++', 'rubygems', 'ruby'],
    'Debian' => ['make', 'g++', 'ruby-dev', 'ruby', 'pkg-config',],
    default  => [],
  }
  ensure_packages($compile_packages)

  # Installing the zabbixapi gem package. We need this gem for
  # communicating with the zabbix-api. This is way better then
  # doing it ourself.
  package { 'zabbixapi':
    ensure   => $zabbixapi_version,
    provider => $puppetgem,
  }
}
