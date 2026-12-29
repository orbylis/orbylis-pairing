unit = configuration_data()
unit.set('libexecdir', libexecdir)

configure_file(input: 'orbylis-pairingd.service.in', output: 'orbylis-pairingd.service', configuration: unit,
               install_dir: prefix / 'lib' / 'systemd' / 'system')
configure_file(input: 'org.orbylis.PairingD1.service.in', output: 'org.orbylis.PairingD1.service',
               configuration: unit, install_dir: datadir / 'dbus-1' / 'system-services')
install_data('org.orbylis.PairingD1.conf', install_dir: datadir / 'dbus-1' / 'system.d')
install_data('org.orbylis.pairing.policy', install_dir: datadir / 'polkit-1' / 'actions')
install_data('orbylis-pairing.firewalld.xml', rename: 'orbylis-pairing.xml',
             install_dir: prefix / 'lib' / 'firewalld' / 'services')
configure_file(input: 'orbylis-pairing-agent.service.in', output: 'orbylis-pairing-agent.service', configuration: unit,
               install_dir: prefix / 'lib' / 'systemd' / 'user')
configure_file(input: 'org.orbylis.PairingAgent.service.in', output: 'org.orbylis.PairingAgent.service',
               configuration: unit, install_dir: datadir / 'dbus-1' / 'services')
configure_file(input: 'org.orbylis.PairingAgent.desktop.in', output: 'org.orbylis.PairingAgent.desktop',
               copy: true, install_dir: datadir / 'applications')
configure_file(input: 'org.orbylis.Pairing1.service.in', output: 'org.orbylis.Pairing1.service',
               configuration: unit, install_dir: datadir / 'dbus-1' / 'services')
install_data('services.d/orbylis-models.conf', install_dir: datadir / 'orbylis-pairing' / 'services.d')
