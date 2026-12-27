# frozen_string_literal: true

require 'spec_helper'

zabbix_version = ENV.fetch('BEAKER_FACTER_zabbix_version', '7.0')

describe 'zabbix::database::mysql' do
  let :node do
    'rspec.puppet.com'
  end

  on_supported_os.each do |os, facts|
    next if facts[:os]['name'] == 'windows'

    context "on #{os}" do
      let :facts do
        facts
      end

      context 'with all defaults' do
        it 'fails' do
          is_expected.not_to compile.with_all_deps
        end
      end

      # path to sql files on Debian and RedHat
      path = (Gem::Version.new(zabbix_version) >= Gem::Version.new('8.0')) ? '/usr/share/zabbix/sql-scripts/mysql/' : '/usr/share/zabbix-sql-scripts/mysql/'

      sql_server = 'server.sql'

      context "when zabbix_type is server and zabbix version is #{zabbix_version}" do
        describe 'and database_port is defined' do
          let :params do
            {
              database_name: 'zabbix-server',
              database_user: 'zabbix-server',
              database_password: 'zabbix-server',
              database_host: 'rspec.puppet.com',
              database_port: 3306,
              zabbix_type: 'server',
              zabbix_version: zabbix_version,
            }
          end

          it { is_expected.to contain_class('zabbix::params') }
          it { is_expected.to contain_class('zabbix::database::mysql') }
          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_exec('zabbix_server_create.sql').with_command("cd #{path} && if [ -f #{sql_server}.gz ]; then gunzip -f #{sql_server}.gz ; fi && mysql -h 'rspec.puppet.com' -u 'zabbix-server' -p'zabbix-server' -P 3306 -D 'zabbix-server' < #{sql_server} && touch /etc/zabbix/.schema.done") }
        end

        describe 'and no database_port is defined' do
          let :params do
            {
              database_name: 'zabbix-server',
              database_user: 'zabbix-server',
              database_password: 'zabbix-server',
              database_host: 'rspec.puppet.com',
              zabbix_type: 'server',
              zabbix_version: zabbix_version,
            }
          end

          it { is_expected.to contain_class('zabbix::params') }
          it { is_expected.to contain_class('zabbix::database::mysql') }
          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_exec('zabbix_server_create.sql').with_command("cd #{path} && if [ -f #{sql_server}.gz ]; then gunzip -f #{sql_server}.gz ; fi && mysql -h 'rspec.puppet.com' -u 'zabbix-server' -p'zabbix-server' -D 'zabbix-server' < #{sql_server} && touch /etc/zabbix/.schema.done") }
        end

        describe 'and database_password is Sensitive' do
          let :params do
            {
              database_name: 'zabbix-server',
              database_user: 'zabbix-server',
              database_password: sensitive('zabbix-server'),
              database_host: 'rspec.puppet.com',
              zabbix_type: 'server',
              zabbix_version: zabbix_version,
            }
          end

          it do
            is_expected.to contain_exec('zabbix_server_create.sql')
              .with(command: sensitive(%r{^.*-p'zabbix-server'.*$}))
          end
        end
      end

      context "when zabbix_type is proxy and zabbix version is #{zabbix_version}" do
        describe 'and database_port is defined' do
          let :params do
            {
              database_name: 'zabbix-proxy',
              database_user: 'zabbix-proxy',
              database_password: 'zabbix-proxy',
              database_host: 'rspec.puppet.com',
              database_port: 3306,
              zabbix_type: 'proxy',
              zabbix_version: zabbix_version,
            }
          end

          it { is_expected.to contain_class('zabbix::params') }
          it { is_expected.to contain_class('zabbix::database::mysql') }
          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_exec('zabbix_proxy_create.sql').with_command("cd #{path} && mysql -h 'rspec.puppet.com' -u 'zabbix-proxy' -p'zabbix-proxy' -P 3306 -D 'zabbix-proxy' < proxy.sql && touch /etc/zabbix/.schema.done") }
        end

        describe 'and no database_port is defined' do
          let :params do
            {
              database_name: 'zabbix-proxy',
              database_user: 'zabbix-proxy',
              database_password: 'zabbix-proxy',
              database_host: 'rspec.puppet.com',
              zabbix_type: 'proxy',
              zabbix_version: zabbix_version,
            }
          end

          it { is_expected.to contain_class('zabbix::params') }
          it { is_expected.to contain_class('zabbix::database::mysql') }
          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_exec('zabbix_proxy_create.sql').with_command("cd #{path} && mysql -h 'rspec.puppet.com' -u 'zabbix-proxy' -p'zabbix-proxy' -D 'zabbix-proxy' < proxy.sql && touch /etc/zabbix/.schema.done") }
        end

        describe 'and database_password is Sensitive' do
          let :params do
            {
              database_name: 'zabbix-proxy',
              database_user: 'zabbix-proxy',
              database_password: sensitive('zabbix-proxy'),
              database_host: 'rspec.puppet.com',
              zabbix_type: 'proxy',
              zabbix_version: zabbix_version,
            }
          end

          it do
            is_expected.to contain_exec('zabbix_proxy_create.sql')
              .with(command: sensitive(%r{^.*-p'zabbix-proxy'.*$}))
          end
        end
      end
    end
  end
end
