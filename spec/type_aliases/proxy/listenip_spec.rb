# frozen_string_literal: true

require 'spec_helper'

describe 'Zabbix::Proxy::Listenip' do
  [
    '10.0.0.5',
    '::1',
    '10.0.0.5,10.0.0.6',
    '127.0.0.1,::1',
    'eth1',
    'eno1',
    'bond0.73',
    'lo',
    'wlan0',
    'br0',
    'docker0',
    ['10.0.0.5'],
    ['10.0.0.5', '::1'],
  ].each do |value|
    it { is_expected.to allow_value(value) }
  end

  [
    '',
    '10.0.0.0/24',
    '10.0.0.5, 10.0.0.6',
    "10.0.0.5\nStartPollers=0",
    "eth1\nStartPollers=0",
    [],
    ['10.0.0.5,10.0.0.6'],
    ['eth1'],
  ].each do |value|
    it { is_expected.not_to allow_value(value) }
  end
end
