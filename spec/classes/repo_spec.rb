# frozen_string_literal: true

require 'spec_helper'

describe 'zabbix::repo' do
  on_supported_os.each do |os, facts|
    context "on #{os}" do
      let :facts do
        facts
      end

      case facts[:os]['family']
      when 'Archlinux', 'FreeBSD', 'Gentoo', 'AIX'
        # rubocop:disable RSpec/RepeatedExample
        it { is_expected.to compile.with_all_deps }
      when 'Debian'

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_class('zabbix::params') }
        it { is_expected.to contain_class('zabbix::repo') }

        it { is_expected.to contain_apt__source('zabbix').with_key({ 'name' => 'zabbix.asc', 'source' => 'https://repo.zabbix.com/zabbix-official-repo.key' }) }

        context 'when repo_location is "https://example.com/foo"' do
          let :params do
            {
              repo_location: 'https://example.com/foo',
            }
          end

          it { is_expected.to contain_apt__source('zabbix').with_location('https://example.com/foo') }
        end

        %w[arm64 aarch64].each do |arch|
          context "on #{arch}" do
            let :facts do
              facts.merge(os: facts[:os].merge(architecture: arch))
            end

            context 'with Zabbix 7.0' do
              let :params do
                {
                  zabbix_version: '7.0',
                  manage_repo: true,
                }
              end

              it { is_expected.to contain_apt__source('zabbix').with_location("http://repo.zabbix.com/zabbix/7.0/#{facts[:os]['name'].downcase}-arm64/") }
            end

            # Zabbix 7.2 and newer have no separate repository for arm64.
            %w[7.2 7.4 8.0].each do |version|
              context "with Zabbix #{version}" do
                let :params do
                  {
                    zabbix_version: version,
                    manage_repo: true,
                  }
                end

                it { is_expected.to contain_apt__source('zabbix').with_location("http://repo.zabbix.com/zabbix/#{version}/stable/#{facts[:os]['name'].downcase}/") }
              end
            end
          end
        end

        context 'on Zabbix 7.0' do
          let :params do
            {
              zabbix_version: '7.0',
              manage_repo: true,
            }
          end

          it { is_expected.to contain_apt__source('zabbix').with_location("http://repo.zabbix.com/zabbix/7.0/#{facts[:os]['name'].downcase}/") }
        end

        %w[7.2 7.4 8.0].each do |version|
          context "on Zabbix #{version}" do
            let :params do
              {
                zabbix_version: version,
                manage_repo: true,
              }
            end

            it { is_expected.to contain_apt__source('zabbix').with_location("http://repo.zabbix.com/zabbix/#{version}/stable/#{facts[:os]['name'].downcase}/") }
          end
        end
      when 'Suse'

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_class('zabbix::params') }
        it { is_expected.to contain_class('zabbix::repo') }

        context 'when manage_repo is true' do
          let :params do
            {
              zabbix_version: '7.0',
              manage_repo: true,
            }
          end

          it { is_expected.to contain_file('/etc/zypp/repos.d/zabbix.repo').with_content(%r{https://repo\.zabbix\.com/zabbix/7\.0/sles/#{facts[:os]['release']['major']}/\$basearch/}) }
          it { is_expected.to contain_file('/etc/zypp/repos.d/zabbix.repo').with_content(%r{gpgkey=https://repo\.zabbix\.com/RPM-GPG-KEY-ZABBIX-B5333005}) }
          it { is_expected.to contain_exec('zypper_refresh_zabbix') }

          context 'with a package tagged zabbix' do
            let :pre_condition do
              "package { 'zabbix-test': ensure => present, tag => 'zabbix' }"
            end

            it { is_expected.to contain_exec('zypper_refresh_zabbix').that_comes_before('Package[zabbix-test]') }
          end
        end
      when 'RedHat'

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_class('zabbix::params') }
        it { is_expected.to contain_class('zabbix::repo') }
        # rubocop:enable RSpec/RepeatedExample

        context 'when repo_location is "https://example.com/foo"' do
          let :params do
            {
              repo_location: 'https://example.com/foo',
            }
          end

          it { is_expected.to contain_yumrepo('zabbix').with_baseurl('https://example.com/foo') }
        end

        context 'when repo_gpg_key_location is "https://example.com/bar"' do
          let :params do
            {
              repo_gpg_key_location: 'https://example.com/bar',
            }
          end

          it { is_expected.to contain_yumrepo('zabbix').with_gpgkey('https://example.com/bar/RPM-GPG-KEY-ZABBIX-B5333005') }
        end

        context 'when unsupported_repo_location is "https://example.com/foo"' do
          let :params do
            {
              unsupported_repo_location: 'https://example.com/foo',
            }
          end

          if facts[:os]['name'] == 'Amazon'
            it { is_expected.not_to contain_yumrepo('zabbix-nonsupported') }
          else
            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_baseurl('https://example.com/foo') }
          end
        end

        context 'when unsupported_repo_gpg_key_location is "https://example.com/bar"' do
          let :params do
            {
              unsupported_repo_gpg_key_location: 'https://example.com/bar',
            }
          end

          if facts[:os]['name'] == 'Amazon'
            it { is_expected.not_to contain_yumrepo('zabbix-nonsupported') }
          else
            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_gpgkey('https://example.com/bar/RPM-GPG-KEY-ZABBIX-79EA5ED4') } if facts[:os]['release']['major'].to_i < 9
            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_gpgkey('https://example.com/bar/RPM-GPG-KEY-ZABBIX-08EFA7DD') } if facts[:os]['release']['major'].to_i >= 9
          end
        end

        major = facts[:os]['release']['major']
        # Zabbix publishes a dedicated repository for Amazon Linux and has no
        # non-supported repository for it.
        repo_name = (facts[:os]['name'] == 'Amazon') ? 'amazonlinux' : 'rhel'

        context "on RedHat #{major} and Zabbix 7.0" do
          let :params do
            {
              zabbix_version: '7.0',
              manage_repo: true,
            }
          end

          it { is_expected.to contain_yumrepo('zabbix').with_baseurl("https://repo.zabbix.com/zabbix/7.0/#{repo_name}/#{major}/$basearch/") }
          it { is_expected.to contain_yumrepo('zabbix').with_gpgkey('https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-B5333005') }

          if facts[:os]['name'] == 'Amazon'
            it { is_expected.not_to contain_yumrepo('zabbix-nonsupported') }
          else
            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_baseurl("https://repo.zabbix.com/non-supported/rhel/#{major}/$basearch/") }

            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_gpgkey('https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-79EA5ED4') } if facts[:os]['release']['major'].to_i < 9
            it { is_expected.to contain_yumrepo('zabbix-nonsupported').with_gpgkey('https://repo.zabbix.com/RPM-GPG-KEY-ZABBIX-08EFA7DD') } if facts[:os]['release']['major'].to_i >= 9
          end
        end

        %w[7.2 7.4 8.0].each do |version|
          context "on RedHat #{major} and Zabbix #{version}" do
            let :params do
              {
                zabbix_version: version,
                manage_repo: true,
              }
            end

            it { is_expected.to contain_yumrepo('zabbix').with_baseurl("https://repo.zabbix.com/zabbix/#{version}/stable/#{repo_name}/#{major}/$basearch/") }
          end
        end
      end
    end
  end
end
