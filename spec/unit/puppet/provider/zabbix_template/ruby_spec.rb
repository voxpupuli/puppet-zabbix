# frozen_string_literal: true

require 'spec_helper'
require 'fakefs/spec_helpers'

describe Puppet::Type.type(:zabbix_template).provider(:ruby) do
  let(:resource) do
    Puppet::Type.type(:zabbix_template).new(
      template_name: 'foo',
      template_source: '/tmp/foo.xml',
      zabbix_version: '7.0',
    )
  end
  let(:provider) { resource.provider }

  it 'be an instance of the correct provider' do
    expect(provider).to be_an_instance_of Puppet::Type::Zabbix_template::ProviderRuby
  end

  %i[create exists? destroy].each do |method|
    it "responds to the instance method #{method}" do
      expect(described_class.new).to respond_to(method)
    end
  end

  describe '#create' do
    let(:configurations) { instance_double(ZabbixApi::Configurations) }
    let(:zbx) { instance_double(ZabbixApi, configurations: configurations) }

    before do
      allow(provider).to receive_messages(zbx: zbx, template_contents: '<zabbix_export/>')
    end

    it 'imports the template with the rules supported by Zabbix 7.0' do
      expect(configurations).to receive(:import) do |arguments|
        expect(arguments[:format]).to eq('xml')
        expect(arguments[:source]).to eq('<zabbix_export/>')

        expect(arguments[:rules].keys).to contain_exactly(
          :discoveryRules,
          :graphs,
          :template_groups,
          :host_groups,
          :httptests,
          :images,
          :items,
          :maps,
          :templateLinkage,
          :templates,
          :templateDashboards,
          :triggers,
          :valueMaps,
        )

        expect(arguments[:rules]).not_to include(
          :groups,
          :applications,
          :screens,
        )
      end

      provider.create
    end
  end
end
