# frozen_string_literal: true

require 'spec_helper'

describe 'zabbix::database' do
  let :node do
    'rspec.puppet.com'
  end

  on_supported_os.each do |os, facts|
    next if facts[:os]['name'] == 'windows'

    context "on #{os}" do
      let :facts do
        facts
      end

      let :pre_condition do
        <<-EOS
          if $facts['os']['family'] == 'Gentoo' {
            # We don't need the package to be installed as its the same for the server.
            class { 'mysql::client':
              package_manage => false,
            }
          }
        EOS
      end

      # The zabbix server was never supposed to work on Gentoo, just the agent
      # We need to skip through those tests
      next if facts[:os]['name'] == 'Gentoo'

      describe 'database_type is postgresql, zabbix_type is server and is multiple host setup' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web_ip: '127.0.0.2',
            zabbix_server_ip: '127.0.0.1',
            database_host_ip: '127.0.0.3',
          }
        end

        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_name('zabbix-server') }
        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_user('zabbix-server') }

        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_database('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_user('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_address('127.0.0.1/32') }

        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_database('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_user('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_address('127.0.0.2/32') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is postgresql, zabbix_type is server and is single node setup' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web_ip: '127.0.0.1',
            zabbix_server_ip: '127.0.0.1',
          }
        end

        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_name('zabbix-server') }
        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_user('zabbix-server') }

        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_database('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_user('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_address('127.0.0.1/32') }

        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_database('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_user('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_address('127.0.0.2/32') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is postgresql, zabbix_type is server and zabbbix_server and a zabbix_web in the some server but zabbix_database is on other server' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web_ip: '127.0.0.1',
            zabbix_server_ip: '127.0.0.1',
            database_host_ip: '127.0.0.2',
          }
        end

        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_name('zabbix-server') }
        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_user('zabbix-server') }

        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_database('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_user('zabbix-server') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-server to access database').with_address('127.0.0.1/32') }

        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_database('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_user('zabbix-server') }
        it { is_expected.not_to contain_postgresql__server__pg_hba_rule('Allow zabbix-web to access database').with_address('127.0.0.2/32') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is postgresql, zabbix_type is proxy' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-proxy',
            database_user: 'zabbix-proxy',
            zabbix_type: 'proxy',
            zabbix_proxy_ip: '127.0.0.1',
          }
        end

        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-proxy to access database').with_database('zabbix-proxy') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-proxy to access database').with_user('zabbix-proxy') }
        it { is_expected.to contain_postgresql__server__pg_hba_rule('Allow zabbix-proxy to access database').with_address('127.0.0.1/32') }
        it { is_expected.to contain_postgresql__server__db('zabbix-proxy') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is postgresql, tablespace is not explicitly set' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
          }
        end

        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_tablespace(nil) }
      end

      describe 'database_type is postgresql, tablespace is explicitly set' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            database_tablespace: 'zabbix',
          }
        end

        it { is_expected.to contain_postgresql__server__db('zabbix-server').with_tablespace('zabbix') }
      end

      describe 'database_type is postgresql, database_password is Sensitive' do
        let :params do
          {
            database_type: 'postgresql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            database_password: sensitive('zabbix-server'),
            zabbix_type: 'server',
          }
        end

        case os
        when 'almalinux-8-x86_64', 'almalinux-9-x86_64', 'amazon-2023-x86_64', 'archlinux-6-x86_64', 'centos-9-x86_64', 'freebsd-14-amd64', 'oraclelinux-8-x86_64', 'oraclelinux-9-x86_64', 'redhat-8-x86_64', 'redhat-9-x86_64', 'rocky-8-x86_64', 'rocky-9-x86_64'
          it do
            is_expected.to contain_postgresql__server__db('zabbix-server')
              .with(password: sensitive('md5b9768638c84ed85657a4ff2c9400fc45'))
          end
        else
          it do
            is_expected.to contain_postgresql__server__db('zabbix-server')
              .with(password: sensitive('SCRAM-SHA-256$4096:emFiYml4LXNlcnZlcg==$BmU1mOTTX4oFmDSFNiPUbZtRh/NvX5Z9FsDR2SLpEtc=:bRD4y6X0+CB+F7mzW2QwotB2J2Sv7zdJFZ+7esciT4c='))
          end
        end
      end

      describe 'database_type is mysql, zabbix_type is server and is multiple host setup' do
        let :params do
          {
            database_type: 'mysql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web: 'node1.example.com',
            zabbix_server: 'node0.example.com',
          }
        end

        it { is_expected.to contain_mysql__db('zabbix-server').with_name('zabbix-server') }
        it { is_expected.to contain_mysql__db('zabbix-server').with_user('zabbix-server') }
        it { is_expected.to contain_mysql__db('zabbix-server').with_host('node0.example.com') }

        it { is_expected.to contain_mysql_user('zabbix-server@node1.example.com').with_name('zabbix-server@node1.example.com') }
        it { is_expected.to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_name('zabbix-server@node1.example.com/zabbix-server.*') }
        it { is_expected.to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_table('zabbix-server.*') }
        it { is_expected.to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_user('zabbix-server@node1.example.com') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is mysql, zabbix_type is server and is a single host setup' do
        let :params do
          {
            database_type: 'mysql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web: 'node0.example.com',
            zabbix_server: 'node0.example.com',
          }
        end

        it { is_expected.to contain_mysql__db('zabbix-server').with_name('zabbix-server') }
        it { is_expected.to contain_mysql__db('zabbix-server').with_user('zabbix-server') }
        it { is_expected.to contain_mysql__db('zabbix-server').with_host('node0.example.com') }

        it { is_expected.not_to contain_mysql_user('zabbix-server@node1.example.com').with_name('zabbix-server@node1.example.com') }
        it { is_expected.not_to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_name('zabbix-server@node1.example.com/zabbix-server.*') }
        it { is_expected.not_to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_table('zabbix-server.*') }
        it { is_expected.not_to contain_mysql_grant('zabbix-server@node1.example.com/zabbix-server.*').with_user('zabbix-server@node1.example.com') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is mysql, database_password is Sensitive' do
        let :params do
          {
            database_type: 'mysql',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'server',
            zabbix_web: 'node0.example.com',
            zabbix_server: 'node0.example.com',
          }
        end

        it { is_expected.to contain_mysql__db('zabbix-server').with(password: 'zabbix_server') }
      end

      describe 'database_type is mysql, zabbix_type is proxy and is a single host setup' do
        let :params do
          {
            database_type: 'mysql',
            database_name: 'zabbix-proxy',
            database_user: 'zabbix-proxy',
            zabbix_type: 'proxy',
            zabbix_proxy: 'node0.example.com',
          }
        end

        it { is_expected.to contain_mysql__db('zabbix-proxy').with_name('zabbix-proxy') }
        it { is_expected.to contain_class('zabbix::params') }
      end

      describe 'database_type is sqlite, zabbix_type is proxy and is a multiple host setup' do
        let :params do
          {
            database_type: 'sqlite',
            database_name: 'zabbix-server',
            database_user: 'zabbix-server',
            zabbix_type: 'proxy',
            zabbix_web: 'node0.example.com',
            zabbix_server: 'node1.example.com',
          }
        end

        it { is_expected.to contain_class('zabbix::database::sqlite') }
        it { is_expected.to contain_class('zabbix::params') }
      end
    end
  end
end
