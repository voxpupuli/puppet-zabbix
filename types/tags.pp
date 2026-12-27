# @summary Type for Zabbix host tags
type Zabbix::Tags = Array[Struct[{ tag => String[1], Optional[value] => String }]]
