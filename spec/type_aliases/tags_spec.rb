# frozen_string_literal: true

require 'spec_helper'

describe 'Zabbix::Tags' do
  [
    [],
    [{ 'tag' => 'env' }],
    [{ 'tag' => 'env', 'value' => 'prod' }, { 'tag' => 'role', 'value' => '' }],
  ].each do |value|
    it { is_expected.to allow_value(value) }
  end

  [
    'env',
    { 'tag' => 'env' },
    [{ 'value' => 'prod' }],
    [{ 'tag' => '' }],
    [{ 'tag' => 'env', 'value' => 1 }],
    [{ 'tag' => 'env', 'foo' => 'bar' }],
  ].each do |value|
    it { is_expected.not_to allow_value(value) }
  end
end
