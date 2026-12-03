# @summary Type for zabbix::proxy ListenIP which can be an IP, an array or comma delimited list of IPs, or a network interface name
#
# Only the format of comma delimited lists and interface names is checked here.
# zabbix::proxy validates each IP in the list and fails if the interface has no IP.
type Zabbix::Proxy::Listenip = Variant[
  Stdlib::IP::Address::Nosubnet,
  Array[Stdlib::IP::Address::Nosubnet, 1],
  Pattern[/\A[0-9a-fA-F:.]+(,[0-9a-fA-F:.]+)+\z/],
  Pattern[/\A\w[\w.:-]*\z/],
]
