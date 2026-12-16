# Install scalable icon
install_data(
  join_paths('icons', 'hicolor', 'scalable', '@0@.svg'.format(project_id)),
  install_dir: join_paths(icondir, 'scalable', 'apps')
)

# Install symbolic icon
install_data(
  join_paths('icons', 'hicolor', 'symbolic', '@0@-symbolic.svg'.format(project_id)),
  install_dir: join_paths(icondir, 'symbolic', 'apps')
)

# Install gschema
install_data(
  '@0@.gschema.xml'.format(project_id),
  install_dir : join_paths(get_option('datadir'), 'glib-2.0', 'schemas')
)

# Validate gschema
if glib_compile_schemas.found()
  test('validate-schema', glib_compile_schemas,
    args: ['--strict', '--dry-run', meson.current_source_dir()])
endif

# Resources
resource_files = files('@0@.gresource.xml'.format(project_id))
resources = gnome.compile_resources('klotski', resource_files)

# Make D-Bus activatable
service_conf = configuration_data()
service_conf.set('bindir', bindir)
service_conf.set('app_id', project_id)
service_conf.set('binary', meson.project_name())

service = project_id + '.service'

configure_file(
  input: service + '.in',
  output: service,
  install: true,
  install_dir: join_paths(datadir, 'dbus-1', 'services'),
  configuration: service_conf
)

# Desktop file
desktop_file = i18n.merge_file(
    input: '@0@.desktop.in'.format(project_id),
    output: '@0@.desktop'.format(project_id),
    po_dir: meson.project_source_root() / 'po',
    type: 'desktop',
    install: true,
    install_dir: join_paths(get_option('datadir'), 'applications')
)

# Validate desktop file
if desktop_file_validate.found()
  test(
    'validate-desktop',
    desktop_file_validate,
    args: [
      desktop_file.full_path()
    ]
  )
endif

# MetaInfo file
metainfo_file = i18n.merge_file(
    input: '@0@.metainfo.xml.in'.format(project_id),
    output: '@0@.metainfo.xml'.format(project_id),
    po_dir: meson.project_source_root() / 'po',
    install: true,
    install_dir: join_paths(get_option('datadir'), 'metainfo')
)

# Validate MetaInfo file
if appstreamcli.found()
  test(
    'validate-metainfo', appstreamcli,
    args: [
      'validate', '--no-net', '--explain', metainfo_file.full_path()
    ]
  )
endif

# Install man page
install_man('@0@.6'.format(meson.project_name()))
