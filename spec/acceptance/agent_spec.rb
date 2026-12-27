# frozen_string_literal: true

require 'spec_helper_acceptance'

zabbix_version = ENV.fetch('BEAKER_FACTER_zabbix_version', '7.0')

describe "zabbix::agent class with zabbix_version #{zabbix_version}" do
  before(:all) do
    prepare_host
  end

  context 'With minimal parameter' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          server               => '192.168.20.11',
          zabbix_package_state => 'latest',
          zabbix_version       => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    # do some basic checks
    describe package('zabbix-agent') do
      it { is_expected.to be_installed }
    end

    describe service('zabbix-agent') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe file('/etc/zabbix/zabbix_agentd.conf') do
      it { is_expected.to be_file }
      its(:content) { is_expected.not_to match %r{ListenIP=} }
    end

    describe port(10_050) do
      it { is_expected.to be_listening }
    end
  end

  context 'With ListenIP set to an IP-Address' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          server               => '192.168.20.11',
          zabbix_package_state => 'latest',
          listenip             => '127.0.0.1',
          zabbix_version       => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    describe file('/etc/zabbix/zabbix_agentd.conf') do
      its(:content) { is_expected.to match %r{ListenIP=127.0.0.1} }
    end
  end

  context 'With ListenIP set to lo' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          server               => '192.168.20.11',
          zabbix_package_state => 'latest',
          listenip             => 'lo',
          zabbix_version       => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    describe file('/etc/zabbix/zabbix_agentd.conf') do
      its(:content) { is_expected.to match %r{ListenIP=127.0.0.1} }
    end
  end
end

describe "zabbix::agent class with agent2 and zabbix_version #{zabbix_version}" do
  before(:all) do
    prepare_host
  end

  context 'With minimal parameter' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          agent_configfile_path => '/etc/zabbix/zabbix_agent2.conf',
          include_dir           => '/etc/zabbix/zabbix_agent2.d',
          include_dir_purge     => false,
          zabbix_package_agent  => 'zabbix-agent2',
          servicename           => 'zabbix-agent2',
          manage_startup_script => false,
          server                => '192.168.20.11',
          zabbix_package_state  => 'latest',
          zabbix_version        => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    # do some basic checks
    describe package('zabbix-agent2') do
      it { is_expected.to be_installed }
    end

    describe service('zabbix-agent2') do
      it { is_expected.to be_running }
      it { is_expected.to be_enabled }
    end

    describe file('/etc/zabbix/zabbix_agent2.conf') do
      it { is_expected.to be_file }
      its(:content) { is_expected.not_to match %r{ListenIP=} }
    end
  end

  context 'With ListenIP set to an IP-Address' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          agent_configfile_path => '/etc/zabbix/zabbix_agent2.conf',
          include_dir           => '/etc/zabbix/zabbix_agent2.d',
          include_dir_purge     => false,
          zabbix_package_agent  => 'zabbix-agent2',
          servicename           => 'zabbix-agent2',
          manage_startup_script => false,
          server                => '192.168.20.11',
          zabbix_package_state  => 'latest',
          listenip              => '127.0.0.1',
          zabbix_version        => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    describe file('/etc/zabbix/zabbix_agent2.conf') do
      its(:content) { is_expected.to match %r{ListenIP=127.0.0.1} }
    end
  end

  context 'With ListenIP set to lo' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::agent':
          agent_configfile_path => '/etc/zabbix/zabbix_agent2.conf',
          include_dir           => '/etc/zabbix/zabbix_agent2.d',
          include_dir_purge     => false,
          zabbix_package_agent  => 'zabbix-agent2',
          servicename           => 'zabbix-agent2',
          manage_startup_script => false,
          server                => '192.168.20.11',
          zabbix_package_state  => 'latest',
          listenip              => 'lo',
          zabbix_version        => '#{zabbix_version}',
        }
        PUPPET
      end
    end

    describe file('/etc/zabbix/zabbix_agent2.conf') do
      its(:content) { is_expected.to match %r{ListenIP=127.0.0.1} }
    end
  end
end

describe "zabbix::agent class with agent2, managed startup script and zabbix_version #{zabbix_version}" do
  before(:all) do
    prepare_host
  end

  it_behaves_like 'an idempotent resource' do
    let(:manifest) do
      <<-PUPPET
      class { 'zabbix::agent':
        agent_configfile_path => '/etc/zabbix/zabbix_agent2.conf',
        include_dir           => '/etc/zabbix/zabbix_agent2.d',
        include_dir_purge     => false,
        zabbix_package_agent  => 'zabbix-agent2',
        servicename           => 'zabbix-agent2',
        manage_startup_script => true,
        server                => '192.168.20.11',
        zabbix_version        => '#{zabbix_version}',
      }
      PUPPET
    end
  end

  describe file('/etc/systemd/system/zabbix-agent2.service') do
    its(:content) { is_expected.to match %r{^ExecStart=/usr/sbin/zabbix_agent2 --foreground -c /etc/zabbix/zabbix_agent2.conf$} }
  end

  describe service('zabbix-agent2') do
    it { is_expected.to be_running }
    it { is_expected.to be_enabled }
  end
end

describe "zabbix::agent class with managed startup script and zabbix_version #{zabbix_version}" do
  before(:all) do
    prepare_host
  end

  agent_manifest = lambda do |service_params|
    <<-PUPPET
    class { 'zabbix::agent':
      server                    => '192.168.20.11',
      manage_startup_script     => true,
      additional_service_params => '#{service_params}',
      zabbix_version            => '#{zabbix_version}',
    }
    PUPPET
  end

  def agent_pid
    shell('systemctl show -p MainPID --value zabbix-agent').stdout.strip
  end

  it 'restarts the service when the startup script changes' do
    apply_manifest(agent_manifest.call('--foreground'), catch_failures: true)
    old_pid = agent_pid
    expect(old_pid).not_to eq('0')

    apply_manifest(agent_manifest.call('-f'), catch_failures: true)
    expect(agent_pid).not_to eq(old_pid)
    expect(shell("tr '\\0' ' ' < /proc/#{agent_pid}/cmdline").stdout).to match(%r{zabbix_agentd -f -c})
  end
end
