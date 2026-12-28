# frozen_string_literal: true

require 'spec_helper_acceptance'

zabbix_version = ENV.fetch('BEAKER_FACTER_zabbix_version', '7.0')

# Archlinux is not supported by zabbix::proxy
describe 'zabbix::proxy class', unless: default[:platform] =~ %r{archlinux} do
  context 'with a postgresql database' do
    before(:all) do
      prepare_host
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::proxy':
          zabbix_version     => "#{zabbix_version}",
          zabbix_server_host => '127.0.0.1',
        }
        PUPPET
      end
    end

    describe package('zabbix-proxy-pgsql') do
      it { is_expected.to be_installed }
    end

    describe service('zabbix-proxy') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe 'port 10051' do
      it 'is listening' do
        retry_on(default, "ss -Htln 'sport = :10051' | grep -q .", max_retries: 30, retry_interval: 1)
      end
    end

    describe command('zabbix_proxy -T -c /etc/zabbix/zabbix_proxy.conf') do
      its(:exit_status) { is_expected.to eq 0 }
    end

    describe command("su - postgres -c \"psql -d zabbix_proxy -tAc 'select count(*) from dbversion'\"") do
      its(:stdout) { is_expected.to match %r{^1$} }
    end
  end

  context 'with a sqlite database' do
    # the sqlite and pgsql proxy packages conflict
    before(:all) do
      prepare_host
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::proxy':
          zabbix_version     => "#{zabbix_version}",
          zabbix_server_host => '127.0.0.1',
          mode               => 1,
          database_type      => 'sqlite',
          # zabbix_proxy does not create the directory of the database file
          database_name      => '/var/lib/zabbix-proxy/zabbix_proxy.db',
        }
        PUPPET
      end
    end

    describe package('zabbix-proxy-sqlite3') do
      it { is_expected.to be_installed }
    end

    describe service('zabbix-proxy') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe 'port 10051' do
      it 'is listening' do
        retry_on(default, "ss -Htln 'sport = :10051' | grep -q .", max_retries: 30, retry_interval: 1)
      end
    end
  end
end
