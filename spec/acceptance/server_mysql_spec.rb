# frozen_string_literal: true

require 'spec_helper_acceptance'

zabbix_version = ENV.fetch('BEAKER_FACTER_zabbix_version', '7.0')

# EL8 ships MariaDB 10.3; Zabbix 7.0 requires 10.5 or later
# EL9 (10.5) and Ubuntu 22.04 (10.6) are too old for Zabbix 8.0, which requires 10.11 or later
# beaker-hostgenerator maps AL2023 to el-9, but it ships MariaDB 10.11
amazon2023 = default.name.start_with?('amazon2023')
unsupported_mariadb = Gem::Version.new(zabbix_version) >= Gem::Version.new('8.0') &&
                      default[:platform] =~ %r{^el-9|^ubuntu-22\.?04} && !amazon2023
describe 'zabbix::server class with a mysql database', unless: (unsupported_mariadb or default[:platform] =~ %r{archlinux|^el-8}) do
  before(:all) do
    prepare_host
  end

  it_behaves_like 'an idempotent resource' do
    let(:manifest) do
      <<-PUPPET
      class { 'zabbix::database':
        database_type => 'mysql',
      }
      -> class { 'zabbix::server':
        database_type  => 'mysql',
        zabbix_version => "#{zabbix_version}",
      }
      PUPPET
    end
  end

  describe package('zabbix-server-mysql') do
    it { is_expected.to be_installed }
  end

  describe service('zabbix-server') do
    it { is_expected.to be_running }
    it { is_expected.to be_enabled }
  end

  describe command("mysql -N -e 'select count(*) from zabbix_server.users'") do
    its(:stdout) { is_expected.to match %r{^[1-9]} }
  end
end
