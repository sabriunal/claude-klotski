project('claude-klotski', 'vala', 'c',
        version: '49.0',
        meson_version: '>= 1.1')

project_id = 'io.github.sabriunal.claude-klotski'
resource_path = '/io/github/sabriunal/claude-klotski'

# used to install help and to compile resources
gnome = import('gnome')
# used for internationalization
i18n = import('i18n')

cc = meson.get_compiler('c')
valac = meson.get_compiler('vala')

gee_dependency = dependency('gee-0.8', version: '>= 0.14.0')
glib_dependency = dependency('glib-2.0', version: '>= 2.80')
gio_dependency = dependency('gio-2.0', version: '>= 2.80')
gtk_dependency = dependency('gtk4', version: '>= 4.20')
adw_dependency = dependency('libadwaita-1', version: '>= 1.8')
rsvg_dependency = dependency('librsvg-2.0', version: '>= 2.52.0')
posix_dependency = valac.find_library('posix')
libm_dependency = cc.find_library('m', required: false) # some platforms do not have libm separated from libc

libgnome_games_support = subproject('libgnome-games-support',
                                    default_options: 'superproject_name=' + meson.project_name())
libgnome_games_support_dependency = libgnome_games_support.get_variable('lggs_dependency')

appstreamcli            = find_program('appstreamcli',          required: false)
desktop_file_validate   = find_program('desktop-file-validate', required: false)
glib_compile_schemas    = find_program('glib-compile-schemas',  required: false)

# Set gettext package name
add_project_arguments('-DGETTEXT_PACKAGE="@0@"'.format (meson.project_name()), language: 'c')

localedir   = join_paths(get_option('prefix'), get_option('localedir'))
datadir     = join_paths(get_option('prefix'), get_option('datadir'))
bindir      = join_paths(get_option('prefix'), get_option('bindir'))
icondir     = join_paths(datadir, 'icons', 'hicolor')

conf = configuration_data ()
conf.set_quoted ('VERSION', meson.project_version())
conf.set_quoted ('GETTEXT_PACKAGE', meson.project_name())
conf.set_quoted ('LOCALEDIR', localedir)
conf.set_quoted ('APP_ID', project_id)
conf.set_quoted ('RESOURCE_PATH', resource_path)

configure_file(output: 'config.h', configuration: conf)
config_h_dir = include_directories('.')

subdir('data')
subdir('help')
subdir('po')
subdir('src')

gnome.post_install(
  glib_compile_schemas: true,
  gtk_update_icon_cache: true,
  update_desktop_database: true,
)
