# frozen_string_literal: true

require 'spec_helper'

describe 'zabbix::php' do
  on_supported_os.each do |os, facts|
    next if facts[:os]['name'] == 'windows'

    context "on #{os}" do
      let :facts do
        facts
      end

      el = facts[:os]['family'] == 'RedHat' && %w[8 9].include?(facts[:os]['release']['major'])

      context 'with all defaults' do
        it { is_expected.to compile.with_all_deps }
        it { is_expected.not_to contain_package('php') }
      end

      context 'with manage_php' do
        let :params do
          { manage_php: '8.3' }
        end

        if el
          it { is_expected.to contain_package('php').with_ensure('8.3').with_provider('dnfmodule') }
        else
          it { is_expected.not_to contain_package('php') }
        end
      end

      context 'with zabbix_version 8.0' do
        let :params do
          { zabbix_version: '8.0' }
        end

        if facts[:os]['family'] == 'RedHat' && facts[:os]['release']['major'] == '9'
          it { is_expected.to contain_package('php').with_ensure('8.2').with_provider('dnfmodule') }
        else
          it { is_expected.not_to contain_package('php') }
        end

        context 'and manage_php' do
          let :params do
            super().merge(manage_php: '8.3')
          end

          if el
            it { is_expected.to contain_package('php').with_ensure('8.3') }
          else
            it { is_expected.not_to contain_package('php') }
          end
        end
      end
    end
  end
end
