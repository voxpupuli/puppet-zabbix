# frozen_string_literal: true

require 'spec_helper_acceptance'

zabbix_version = ENV.fetch('BEAKER_FACTER_zabbix_version', '7.0')

min_php = (Gem::Version.new(zabbix_version) >= Gem::Version.new('8.0')) ? '8.2' : '8.0'
web_root = (Gem::Version.new(zabbix_version) >= Gem::Version.new('8.0')) ? '/usr/share/zabbix/ui' : '/usr/share/zabbix'

old_php = Gem::Version.new(zabbix_version) >= Gem::Version.new('8.0') && default[:platform] =~ %r{^ubuntu-22\.?04}

reset_host = lambda do
  prepare_host
  shell("dnf -y remove 'php*' || true; dnf -y module reset php") if fact('os.family') == 'RedHat' && %w[8 9].include?(fact('os.release.major'))
end

shared_examples 'a frontend with a supported PHP version' do
  describe command("echo '<?php echo PHP_VERSION;' > #{web_root}/php_version.php && curl -s http://localhost/php_version.php"), if: !old_php do
    its(:stdout) { is_expected.to(satisfy { |v| Gem::Version.new(v) >= Gem::Version.new(min_php) }) }
  end
end

describe 'zabbix::web class', unless: default[:platform] =~ %r{archlinux} do
  context 'without zabbix::server' do
    before(:all) { instance_exec(&reset_host) }

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::web':
          zabbix_version => '#{zabbix_version}',
          zabbix_url     => 'localhost',
        }
        PUPPET
      end
    end

    it_behaves_like 'a frontend with a supported PHP version'
  end

  context 'with zabbix::server declared first' do
    before(:all) { instance_exec(&reset_host) }

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<-PUPPET
        class { 'zabbix::database': }
        -> class { 'zabbix::server':
          zabbix_version => '#{zabbix_version}',
        }
        -> class { 'zabbix::web':
          zabbix_version => '#{zabbix_version}',
          zabbix_url     => 'localhost',
        }
        PUPPET
      end
    end

    it_behaves_like 'a frontend with a supported PHP version'
  end
end
