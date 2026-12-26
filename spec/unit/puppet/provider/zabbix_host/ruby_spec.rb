# frozen_string_literal: true

require 'spec_helper'
require 'fakefs/spec_helpers'

describe Puppet::Type.type(:zabbix_host).provider(:ruby) do
  let(:resource) do
    Puppet::Type.type(:zabbix_host).new(
      hostname: 'test1.example.com',
    )
  end
  let(:provider) { resource.provider }

  it 'be an instance of the correct provider' do
    expect(provider).to be_an_instance_of Puppet::Type::Zabbix_host::ProviderRuby
  end

  %i[instances prefetch].each do |method|
    it "responds to the class method #{method}" do
      expect(described_class).to respond_to(method)
    end
  end

  %i[create exists? destroy get_groupids get_templateids ipaddress use_ip port groups templates macros proxy].each do |method|
    it "responds to the instance method #{method}" do
      expect(described_class.new).to respond_to(method)
    end
  end

  describe '.instances' do
    let(:zbx) { instance_double(ZabbixApi, proxies: instance_double(ZabbixApi::Proxies, all: {}), query: [api_host]) }
    let(:api_host) do
      {
        'hostid' => '10084',
        'host' => 'test1.example.com',
        'proxy_hostid' => '0',
        'tls_accept' => '1',
        'tls_connect' => '1',
        'tls_issuer' => '',
        'tls_subject' => '',
        'interfaces' => interfaces,
        'groups' => [{ 'name' => 'Linux servers' }],
        'parentTemplates' => [{ 'host' => 'Linux by Zabbix agent' }],
        'macros' => [],
      }
    end

    before do
      allow(described_class).to receive(:zbx).and_return(zbx)
    end

    context 'with a main interface' do
      let(:interfaces) do
        [
          { 'interfaceid' => '2', 'type' => '1', 'main' => '0', 'ip' => '192.0.2.2', 'port' => '10050', 'useip' => '1', 'details' => [] },
          { 'interfaceid' => '1', 'type' => '1', 'main' => '1', 'ip' => '192.0.2.1', 'port' => '10050', 'useip' => '1', 'details' => [] },
        ]
      end

      it 'uses the main interface' do
        host = described_class.instances.first
        expect(host.interfaceid).to eq(1)
        expect(host.ipaddress).to eq('192.0.2.1')
        expect(host.use_ip).to be(true)
        expect(host.port).to eq(10_050)
      end
    end

    context 'without interfaces' do
      let(:interfaces) { [] }

      it 'returns the host' do
        host = described_class.instances.first
        expect(host.name).to eq('test1.example.com')
        expect(host.groups).to eq(['Linux servers'])
        expect(host.use_ip).to be(false)
      end
    end
  end
end
