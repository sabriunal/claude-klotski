executable(meson.project_name(), [
        'config.vapi',
        'gnome-klotski.vala',
        'klotski-window.vala',
        'puzzle.vala',
        'puzzle-view.vala'
     ] + resources,
    install: true,
    c_args: [
        '-include', 'config.h',
        '-w'
    ],
    vala_args: [
        '--gresources', resource_files,
        '--enable-experimental-non-null'
    ],
    dependencies: [
        adw_dependency,
        gee_dependency,
        gio_dependency,
        glib_dependency,
        gtk_dependency,
        libgnome_games_support_dependency,
        libm_dependency,
        posix_dependency,
        rsvg_dependency
    ]
)
