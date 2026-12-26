# @summary If enabled, this will install the repository used for installing zabbix
# @param manage_repo When true, it will create repository for installing the server.
# @param manage_apt Whether the module should manage apt repositories for Debian based systems.
# @param zabbix_version This is the zabbix version.
# @param repo_location A custom repo location (e.g. your own mirror)
# @param repo_gpg_key_location 
#   A custom repo GPG key location (e.g. an airlocked copy of the gpg key)
# @param frontend_repo_location A custom repo location for frontend package.
# @param unsupported_repo_location
#   A custom repo location for unsupported content (e.g. your own mirror)
#   Currently only supported under RedHat based systems.
#   Ignored on Amazon Linux, which has no non-supported repository.
# @param unsupported_repo_gpg_key_location
#   A custom repo GPG key location (e.g. an airlocked copy of the gpg key)
# @author Werner Dijkerman <ikben@werner-dijkerman.nl>
# @author Tim Meusel <tim@bastelfreak.de>
class zabbix::repo (
  Boolean                   $manage_repo                       = $zabbix::params::manage_repo,
  Boolean                   $manage_apt                        = $zabbix::params::manage_apt,
  Optional[Stdlib::HTTPUrl] $repo_location                     = $zabbix::params::repo_location,
  Optional[Stdlib::HTTPUrl] $repo_gpg_key_location             = $zabbix::params::repo_gpg_key_location,
  Optional[Stdlib::HTTPUrl] $frontend_repo_location            = $zabbix::params::frontend_repo_location,
  Optional[Stdlib::HTTPUrl] $unsupported_repo_location         = $zabbix::params::unsupported_repo_location,
  Optional[Stdlib::HTTPUrl] $unsupported_repo_gpg_key_location = $zabbix::params::unsupported_repo_gpg_key_location,
  String[1]                 $zabbix_version                    = $zabbix::params::zabbix_version,
) inherits zabbix::params {
  if $manage_repo {
    # Zabbix 7.2 and newer moved the package repositories under stable/.
    if versioncmp($zabbix_version, '7.2') >= 0 {
      $repo_stability = 'stable/'
    } else {
      $repo_stability = ''
    }

    case $facts['os']['family'] {
      'RedHat': {
        $majorrelease = $facts['os']['release']['major']
        $_gpgkey_zabbix = $repo_gpg_key_location ? {
          undef   => 'https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-B5333005',
          default => "${repo_gpg_key_location}/RPM-GPG-KEY-ZABBIX-B5333005",
        }

        # Amazon Linux is part of the RedHat osfamily, but Zabbix publishes a
        # separate repository for it and has no non-supported repository.
        if $facts['os']['name'] == 'Amazon' {
          $_repo_location = $repo_location ? {
            undef   => "https://repo.zabbix.com/zabbix/${zabbix_version}/${repo_stability}amazonlinux/${majorrelease}/\$basearch/",
            default => $repo_location,
          }
        } else {
          $_repo_location = $repo_location ? {
            undef   => "https://repo.zabbix.com/zabbix/${zabbix_version}/${repo_stability}rhel/${majorrelease}/\$basearch/",
            default => $repo_location,
          }
        }
        yumrepo { 'zabbix':
          name     => "Zabbix_${majorrelease}_${facts['os']['architecture']}",
          descr    => "Zabbix_${majorrelease}_${facts['os']['architecture']}",
          baseurl  => $_repo_location,
          gpgcheck => '1',
          gpgkey   => $_gpgkey_zabbix,
          priority => '1',
        }

        unless $facts['os']['name'] == 'Amazon' {
          if versioncmp(fact('os.release.major'), '9') >= 0 {
            $_gpgkey_nonsupported = $unsupported_repo_gpg_key_location ? {
              undef   => 'https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-08EFA7DD',
              default => "${unsupported_repo_gpg_key_location}/RPM-GPG-KEY-ZABBIX-08EFA7DD",
            }
          } else {
            $_gpgkey_nonsupported = $unsupported_repo_gpg_key_location ? {
              undef   => 'https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-79EA5ED4',
              default => "${unsupported_repo_gpg_key_location}/RPM-GPG-KEY-ZABBIX-79EA5ED4",
            }
          }

          $_unsupported_repo_location = $unsupported_repo_location ? {
            undef   => "https://repo.zabbix.com/non-supported/rhel/${majorrelease}/\$basearch/",
            default => $unsupported_repo_location,
          }

          yumrepo { 'zabbix-nonsupported':
            name     => "Zabbix_nonsupported_${majorrelease}_${facts['os']['architecture']}",
            descr    => "Zabbix_nonsupported_${majorrelease}_${facts['os']['architecture']}",
            baseurl  => $_unsupported_repo_location,
            gpgcheck => '1',
            gpgkey   => $_gpgkey_nonsupported,
            priority => '1',
          }
        }
      }
      'Debian': {
        if ($manage_apt) {
          # We would like to provide the repos with https urls instead of http
          # this requires the apt-transport-https package, but we don't want to manage
          # that package here. That should be handled in a profile :(
          # somebody should implement https here but make it optional
          include apt
        }

        if ($facts['os']['distro']['id'] == 'Raspbian') {
          $operatingsystem = 'raspbian'
        } elsif $facts['os']['architecture'] in ['arm64', 'aarch64'] and versioncmp($zabbix_version, '7.2') < 0 {
          # Zabbix older than 7.2 has a separate repository for arm64.
          # arm64 is the Debian name, but some facter versions report aarch64 instead
          $operatingsystem = "${downcase($facts['os']['name'])}-arm64"
        } else {
          $operatingsystem = downcase($facts['os']['name'])
        }
        case $facts['os']['release']['full'] {
          /\/sid$/: { $releasename = regsubst($facts['os']['release']['full'], '/sid$', '') }
          default: { $releasename = $facts['os']['distro']['codename'] }
        }

        $_repo_location = $repo_location ? {
          undef   => "http://repo.zabbix.com/zabbix/${zabbix_version}/${repo_stability}${operatingsystem}/",
          default => $repo_location,
        }

        $_gpgkey_zabbix = $repo_gpg_key_location ? {
          undef   => 'https://repo.zabbix.com/zabbix-official-repo.key',
          default => "${repo_gpg_key_location}/zabbix-official-repo.key",
        }

        # Debian 11 provides Zabbix 5.0 by default. This can cause problems for 4.0 versions
        $pinpriority = $facts['os']['release']['major'] ? {
          '11'    => 1000,
          default => undef,
        }
        apt::source { 'zabbix':
          location => $_repo_location,
          repos    => 'main',
          release  => $releasename,
          pin      => $pinpriority,
          key      => {
            name   => 'zabbix.asc',
            source => $_gpgkey_zabbix,
          },
        }

        Apt::Source['zabbix'] -> Package<|tag == 'zabbix'|>
        Class['Apt::Update'] -> Package<|tag == 'zabbix'|>
      }
      'Suse': {
        $majorrelease = $facts['os']['release']['major']
        $_repo_location = $repo_location ? {
          undef   => "https://repo.zabbix.com/zabbix/${zabbix_version}/sles/${majorrelease}/\$basearch/",
          default => $repo_location,
        }
        $_gpgkey_zabbix = $repo_gpg_key_location ? {
          undef   => 'https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-B5333005',
          default => "${repo_gpg_key_location}/RPM-GPG-KEY-ZABBIX-B5333005",
        }

        file { '/etc/zypp/repos.d/zabbix.repo':
          ensure  => file,
          owner   => 'root',
          group   => 'root',
          mode    => '0644',
          content => epp('zabbix/repo/zypper.repo.epp', { 'repo_location' => $_repo_location, 'gpgkey' => $_gpgkey_zabbix }),
        }

        exec { 'zypper_refresh_zabbix':
          command     => 'zypper --gpg-auto-import-keys refresh zabbix',
          path        => ['/usr/bin', '/usr/sbin', '/bin', '/sbin'],
          refreshonly => true,
          subscribe   => File['/etc/zypp/repos.d/zabbix.repo'],
        }

        File['/etc/zypp/repos.d/zabbix.repo'] -> Package<|tag == 'zabbix'|>
        Exec['zypper_refresh_zabbix'] -> Package<|tag == 'zabbix'|>
      }
      default: {
        fail("Managing a repo on ${facts['os']['family']} is currently not implemented")
      }
    }
  } # end if ($manage_repo)
}
