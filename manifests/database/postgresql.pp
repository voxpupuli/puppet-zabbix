# @summary This will install and load the sql files for the tables and other data which is needed for zabbix.
# @api private
# @param zabbix_type Zabbix component type. Can be one of: proxy, server
# @param zabbix_version This is the zabbix version
# @param database_schema_path The path to the directory containing the .sql schema files
# @param database_name Name of the database to connect to
# @param database_user Username to use to connect to the database
# @param database_password Password to use to connect to the database
# @param database_host Hostname to use to connect to the database
# @param database_port Database port to be used for the import process.
# @param database_path Path to the database executable
# @author Werner Dijkerman <ikben@werner-dijkerman.nl>
class zabbix::database::postgresql (
  Variant[Sensitive[String], String] $database_password,
  $zabbix_type                                          = '',
  $zabbix_version                                       = $zabbix::params::zabbix_version,
  $database_schema_path                                 = '',
  $database_name                                        = '',
  $database_user                                        = '',
  $database_host                                        = '',
  Stdlib::Port::Unprivileged $database_port             = 5432,
  $database_path                                        = $zabbix::params::database_path,
) inherits zabbix::params {
  assert_private()

  # TODO: use EPP instead of ERB, as EPP can handle Sensitive natively
  $database_password_unsensitive = $database_password.unwrap

  if $database_schema_path != false and $database_schema_path != '' {
    $schema_path = $database_schema_path
  } else {
    $schema_path = versioncmp($zabbix_version, '8.0') >= 0 ? {
      true    => '/usr/share/zabbix/sql-scripts/postgresql/',
      default => '/usr/share/zabbix-sql-scripts/postgresql/',
    }
  }

  $done_file = '/etc/zabbix/.schema.done'
  $schema_file = case $zabbix_type {
    'proxy': {
      'proxy.sql'
    }
    default: {
      'server.sql'
    }
  }

  $command = "cd ${schema_path} && if [ -f ${schema_file}.gz ]; then zcat ${schema_file}.gz | psql ; else psql -f ${schema_file}; fi && touch ${done_file}"
  $exec_env = [
    "PGHOST=${database_host}",
    "PGPORT=${database_port}",
    "PGUSER=${database_user}",
    "PGPASSWORD=${database_password_unsensitive}",
    "PGDATABASE=${database_name}",
  ]

  exec { 'zabbix_create.sql':
    command     => $command,
    path        => "/bin:/usr/bin:/usr/local/sbin:/usr/local/bin:${database_path}",
    creates     => $done_file,
    provider    => 'shell',
    environment => if $database_password =~ Sensitive {
      Sensitive($exec_env)
    } else {
      $exec_env
    },
  }
}
