# frozen_string_literal: true

require_relative '../zabbix'
Puppet::Type.type(:zabbix_host).provide(:ruby, parent: Puppet::Provider::Zabbix) do
  desc 'Puppet provider for managing Zabbix hosts. It uses the Zabbix API to create, read, update and delete hosts.'
  confine feature: :zabbixapi

  def self.supports_proxy_groups?
    Gem::Version.new(zbx.client.api_version) >= Gem::Version.new('7.0.0')
  end

  def supports_proxy_groups?
    self.class.supports_proxy_groups?
  end

  def self.instances
    proxies = zbx.proxies.all
    proxygroups = supports_proxy_groups? ? zbx.proxygroup.all : {}

    output_fields = %w[host proxyid tls_accept tls_connect tls_issuer tls_subject]
    output_fields << 'proxy_groupid' if supports_proxy_groups?

    api_hosts = zbx.query(
      method: 'host.get',
      params: {
        selectParentTemplates: ['host'],
        selectInterfaces: %w[interfaceid type main ip port useip details],
        selectGroups: ['name'],
        selectMacros: %w[macro value],
        selectTags: %w[tag value automatic],
        output: output_fields,
      },
    )

    api_hosts.map do |h|
      # only select the default interface for given host
      # there is only 1 interface that can be default
      # hosts without interfaces (e.g. HTTP agent or trapper only) have none
      interface = Array(h['interfaces']).find { |i| i['main'].to_i == 1 } || {}
      use_ip = !interface['useip'].to_i.zero?
      proxy_select = proxies.select { |_name, id| id == h['proxyid'] }.keys.first
      proxy_select = '' if proxy_select.nil?

      proxygroup_select = ''
      if supports_proxy_groups?
        proxygroup_select = proxygroups.select { |_name, id| id == h['proxy_groupid'] }.keys.first
        proxygroup_select = '' if proxygroup_select.nil?
      end

      new(
        ensure: :present,
        id: h['hostid'].to_i,
        name: h['host'],
        interfaceid: interface['interfaceid'].to_i,
        ipaddress: interface['ip'],
        use_ip: use_ip,
        port: interface['port'].to_i,
        groups: h['groups'].map { |g| g['name'] },
        group_create: nil,
        templates: h['parentTemplates'].map { |x| x['host'] },
        macros: h['macros'].map { |macro| { macro['macro'] => macro['value'] } },
        # automatic (LLD) tags are not managed and host.update never removes them
        tags: (h['tags'] || []).reject { |tag| tag['automatic'].to_i == 1 }.map { |tag| { 'tag' => tag['tag'], 'value' => tag['value'].to_s } },
        proxy: proxy_select,
        proxygroup: proxygroup_select,
        interfacetype: interface['type'].to_i,
        interfacedetails: interface['details'],
        tls_accept: h['tls_accept'].to_i,
        tls_connect: h['tls_connect'].to_i,
        tls_issuer: h['tls_issuer'].to_s,
        tls_subject: h['tls_subject'].to_s,
      )
    end
  end

  def self.prefetch(resources)
    instances.each do |prov|
      if (resource = resources[prov.name])
        resource.provider = prov
      end
    end
  end

  def create
    template_ids = get_templateids(@resource[:templates])
    templates = transform_to_array_hash('templateid', template_ids)

    gids = get_groupids(@resource[:groups], @resource[:group_create])
    groups = transform_to_array_hash('groupid', gids)

    proxyid = (@resource[:proxy].nil? || @resource[:proxy].empty?) ? nil : zbx.proxies.get_id(name: @resource[:proxy])
    proxy_groupid = nil
    if supports_proxy_groups?
      proxy_groupid = (@resource[:proxygroup].nil? || @resource[:proxygroup].empty?) ? nil : zbx.proxygroup.get_id(name: @resource[:proxygroup])
    end
    monitored_by = if proxy_groupid
                     2
                   elsif proxyid
                     1
                   else
                     0
                   end

    tls_accept = @resource[:tls_accept].nil? ? 1 : @resource[:tls_accept]
    tls_connect = @resource[:tls_connect].nil? ? 1 : @resource[:tls_connect]

    host_params = {
      host: @resource[:hostname],
      proxyid: proxyid,
      proxy_groupid: proxy_groupid,
      monitored_by: monitored_by,
      interfaces: [
        {
          type: @resource[:interfacetype].nil? ? 1 : @resource[:interfacetype],
          main: 1,
          ip: @resource[:ipaddress].nil? ? '' : @resource[:ipaddress],
          dns: @resource[:hostname],
          port: @resource[:port],
          useip: @resource[:use_ip] ? 1 : 0,
          details: @resource[:interfacedetails].nil? ? {} : @resource[:interfacedetails],
        },
      ],
      templates: templates,
      groups: groups,
      tags: @resource[:tags].nil? ? [] : @resource[:tags],
      tls_connect: tls_connect,
      tls_accept: tls_accept,
      tls_issuer: @resource[:tls_issuer].nil? ? '' : @resource[:tls_issuer],
      tls_subject: @resource[:tls_subject].nil? ? '' : @resource[:tls_subject],
    }

    unless supports_proxy_groups?
      host_params.delete(:proxy_groupid)
      host_params.delete(:monitored_by)
    end
    host_params.delete(:proxyid) if host_params[:proxy_groupid] || host_params[:proxyid].nil?
    host_params.delete(:proxy_groupid) if host_params[:proxy_groupid].nil?

    # Now we create the host
    zbx.hosts.create(host_params)
  end

  def exists?
    @property_hash[:ensure] == :present
  end

  def destroy
    zbx.hosts.delete(zbx.hosts.get_id(host: @resource[:hostname]))
  end

  #
  # Helper methods
  #
  def get_groupids(group_array, create)
    groupids = []
    group_array.each do |g|
      id = zbx.hostgroups.get_id(name: g)
      if id.nil?
        raise Puppet::Error, "The hostgroup (#{g}) does not exist in zabbix. Please use the correct one or set group_create => true." unless create

        groupids << zbx.hostgroups.create(name: g)
      else
        groupids << id
      end
    end
    groupids
  end

  def get_templateids(template_array)
    templateids = []
    template_array.each do |t|
      template_id = zbx.templates.get_id(host: t)
      raise Puppet::Error, "The template #{t} does not exist in Zabbix. Please use a correct one." if template_id.nil?

      templateids << template_id
    end
    templateids
  end

  #
  # zabbix_host properties
  #
  mk_resource_methods

  def ipaddress=(string)
    zbx.query(
      method: 'hostinterface.update',
      params: {
        interfaceid: @property_hash[:interfaceid],
        ip: string,
      },
    )
  end

  def use_ip=(boolean)
    zbx.query(
      method: 'hostinterface.update',
      params: {
        interfaceid: @property_hash[:interfaceid],
        useip: boolean ? 1 : 0,
        dns: @resource[:hostname],
      },
    )
  end

  def port=(int)
    zbx.query(
      method: 'hostinterface.update',
      params: {
        interfaceid: @property_hash[:interfaceid],
        port: int,
      },
    )
  end

  def interfacetype=(int)
    zbx.query(
      method: 'hostinterface.update',
      params: {
        interfaceid: @property_hash[:interfaceid],
        type: int,
      },
    )
  end

  def interfacedetails=(hash)
    zbx.query(
      method: 'hostinterface.update',
      params: {
        interfaceid: @property_hash[:interfaceid],
        details: hash,
      },
    )
  end

  def groups=(hostgroups)
    gids = get_groupids(hostgroups, @resource[:group_create])
    groups = transform_to_array_hash('groupid', gids)

    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      groups: groups,
    )
  end

  def templates=(array)
    should_template_ids = get_templateids(array)

    # Get templates we have to clear. Unlinking only isn't really helpful.
    is_template_ids = zbx.query(
      method: 'host.get',
      params: {
        hostids: @property_hash[:id],
        selectParentTemplates: ['templateid'],
        output: ['host'],
      },
    ).first['parentTemplates'].map { |t| t['templateid'].to_i }
    templates_clear = is_template_ids - should_template_ids

    zbx.query(
      method: 'host.update',
      params: {
        hostid: @property_hash[:id],
        templates: transform_to_array_hash('templateid', should_template_ids),
        templates_clear: transform_to_array_hash('templateid', templates_clear),
      },
    )
  end

  def macros=(array)
    macroarray = array.map { |macro| { 'macro' => macro.first[0], 'value' => macro.first[1] } }
    zbx.query(
      method: 'host.update',
      params: {
        hostid: @property_hash[:id],
        macros: macroarray,
      },
    )
  end

  def tags=(array)
    zbx.query(
      method: 'host.update',
      params: {
        hostid: @property_hash[:id],
        tags: array,
      },
    )
  end

  def proxy=(string)
    params = {
      host: @resource[:hostname],
      proxyid: zbx.proxies.get_id(name: string),
    }
    params[:monitored_by] = '1' if supports_proxy_groups?
    zbx.hosts.create_or_update(params)
  end

  def proxygroup=(string)
    raise Puppet::Error, 'Proxy groups are only supported in Zabbix >= 7.0' unless supports_proxy_groups?

    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      monitored_by: '2',
      proxy_groupid: zbx.proxygroup.get_id(name: string),
    )
  end

  def tls_connect=(int)
    @property_hash[:tls_connect] = int
    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      tls_connect: @property_hash[:tls_connect].nil? ? 1 : @property_hash[:tls_connect],
    )
  end

  def tls_accept=(int)
    @property_hash[:tls_accept] = int

    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      tls_accept: @property_hash[:tls_accept].nil? ? 1 : @property_hash[:tls_accept],
    )
  end

  def tls_issuer=(string)
    @property_hash[:tls_issuer] = string
    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      tls_issuer: @property_hash[:tls_issuer].nil? ? '' : @property_hash[:tls_issuer],
    )
  end

  def tls_subject=(string)
    @property_hash[:tls_subject] = string
    zbx.hosts.create_or_update(
      host: @resource[:hostname],
      tls_subject: @property_hash[:tls_subject].nil? ? '' : @property_hash[:tls_subject],
    )
  end
end
