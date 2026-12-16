/*
   This file is part of GNOME Klotski.

   Copyright (C) 2010-2013 Robert Ancell

   GNOME Klotski is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   GNOME Klotski is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License along
   with GNOME Klotski.  If not, see <https://www.gnu.org/licenses/>.
*/


using Gtk;

[GtkTemplate (ui = "/io/github/sabriunal/claude-klotski/ui/klotski-window.ui")]
private class KlotskiWindow : Adw.ApplicationWindow
{
    /* Puzzle Info */
    private struct LevelInfo
    {
        string  name;
        uint8   group;
        uint8   width;
        uint8   height;
        string  data;
    }

    private const uint8 N_PACKS = 3;
    private const string [] PACK_NAMES = { "huarong", "challenge", "skill" };

    /* Settings */
    private GLib.Settings settings;

    private const string KEY_LEVEL = "level";

    /* Widgets */
    [GtkChild] private unowned Adw.WindowTitle  window_title;
    [GtkChild] private unowned Adw.ToastOverlay toast_overlay;
    [GtkChild] private unowned Stack            stack_packs;
    [GtkChild] private unowned Stack            stack_puzzles;
    [GtkChild] private unowned Popover          puzzles_popover;
    [GtkChild] private unowned MenuButton       puzzles_menubutton;
    [GtkChild] private unowned MenuButton       game_menubutton;
    [GtkChild] private unowned Box              main_box;

    [GtkChild] private unowned ListBox          listbox_huarong;
    [GtkChild] private unowned ListBox          listbox_challenge;
    [GtkChild] private unowned ListBox          listbox_skill;

    private PuzzleView view;

    /* Actions, to disable or enable */
    private SimpleAction prev_pack;
    private SimpleAction next_pack;
    private SimpleAction prev_puzzle;
    private SimpleAction next_puzzle;
    private SimpleAction start_game;
    private SimpleAction toggle_game_menu;

    /* The game being played */
    private bool puzzle_init_done = false;
    private Puzzle puzzle;
    private bool completed_notified = false;

    private int current_pack = -1;
    private int current_level = -1;

    private Games.Scores.Context scores_context;

    /* One row per level, in the list box of its pack */
    private ListBoxRow [] puzzles_rows;
    private Image [] solved_images;
    private bool updating_selection = false;

    /* The "puzzle name" remarks provide context for translation. Add new
     * puzzles at the end, or you'll mess up saved scores.
     */
    private static Gee.List<Games.Scores.Category> score_categories;
    /* Warning: reordering these will screw up saved scores and solved states. */
    private const LevelInfo levels [] =
    {
        /* Translators: puzzle name */
        {   N_("Only 18 Steps"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#m**n#" +
            "#cdef#" +
            "#ghij#" +
            "#k  l#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Daisy"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdef#" +
            "#zghi#" +
            "#j  k#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Violet"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdef#" +
            "#cghi#" +
            "#j  k#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Poppy"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdde#" +
            "#fghi#" +
            "#j  k#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Pansy"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdef#" +
            "#cghf#" +
            "#i  j#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Snowdrop"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdde#" +
            "#cfgh#" +
            "#i  j#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name — sometimes called by french name "L’Âne Rouge" (with the same meaning) */
        {   N_("Red Donkey"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**b#" +
            "#a**b#" +
            "#cdde#" +
            "#cfge#" +
            "#h  i#" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Trail"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**c#" +
            "#a**c#" +
            "#eddg#" +
            "#hffj#" +
            "# ii #" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Ambush"), /* group */ 0,
            /* width and height */ 6, 9,
            "######" +
            "#a**c#" +
            "#d**e#" +
            "#dffe#" +
            "#ghhi#" +
            "# jj #" +
            "##--##" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Agatka"), /* group */ 1,
            /* width and height */ 7, 7,
            "..     " +
            ".      " +
            "#####--" +
            "#**aab-" +
            "#*ccde#" +
            "#fgh  #" +
            "#######" },

        /* Translators: puzzle name */
        {   N_("Success"), /* group */ 1,
            /* width and height */ 9, 6,
            "#######  " +
            "#**bbc#  " +
            "#defgh#  " +
            "#ijkgh-  " +
            "#llk  #  " +
            "#######.." },

        /* Translators: puzzle name */
        {   N_("Bone"), /* group */ 1,
            /* width and height */ 6, 9,
            "######" +
            "#abc*#" +
            "# dd*#" +
            "# ee*#" +
            "# fgh#" +
            "##-###" +
            "     ." +
            "     ." +
            "     ." },

        /* Translators: puzzle name */
        {   N_("Fortune"), /* group */ 1,
            /* width and height */ 7, 10,
            "     .." +
            "     . " +
            "####-. " +
            "#ab  - " +
            "#ccd # " +
            "#ccd # " +
            "#**ee# " +
            "#*fgh# " +
            "#*iih# " +
            "###### " },

        /* Translators: puzzle name */
        {   N_("Fool"), /* group */ 1,
            /* width and height */ 10, 6,
            "  ########" +
            "  -aabc  #" +
            "  #aabdef#" +
            "  #ijggef#" +
            "  #klhh**#" +
            "..########" },

        /* Translators: puzzle name */
        {   N_("Solomon"), /* group */ 1,
            /* width and height */ 7, 9,
            " .     " +
            "..     " +
            "#--####" +
            "#  aab#" +
            "# cdfb#" +
            "#hcefg#" +
            "#hijk*#" +
            "#hll**#" +
            "#######" },

        /* Translators: puzzle name */
        {   N_("Cleopatra"), /* group */ 1,
            /* width and height */ 6, 8,
            "######" +
            "#abcd#" +
            "#**ee#" +
            "#f*g #" +
            "#fh i-" +
            "####--" +
            "    .." +
            "     ." },

        /* Translators: puzzle name */
        {   N_("Shark"), /* group */ 1,
            /* width and height */ 11, 8,
            "########   " +
            "#nrr s #   " +
            "#n*op q#   " +
            "#***jml#   " +
            "#hhijkl#   " +
            "#ffcddg-   " +
            "#abcdde- . " +
            "########..." },

        /* Translators: puzzle name */
        {   N_("Rome"), /* group */ 1,
            /* width and height */ 8, 8,
            "########" +
            "#abcc**#" +
            "#ddeef*#" +
            "#ddghfi#" +
            "#   jki#" +
            "#--#####" +
            " ..     " +
            "  .     " },

        /* Translators: puzzle name */
        {   N_("Pennant Puzzle"), /* group */ 1,
            /* width and height */ 6, 9,
            "######" +
            "#**aa#" +
            "#**bb#" +
            "#de  #" +
            "#fghh#" +
            "#fgii#" +
            "#--###" +
            "    .." +
            "    .." },

        /* Translators: puzzle name */
        {   N_("Ithaca"), /* group */ 2,
            /* width and height */ 19, 19,
            ".aaaaaaaaaaaaaaaaab" +
            "..  cddeffffffffffb" +
            " .. cddeffffffffffb" +
            "  . cddeffffffffffb" +
            "ggg-############hhb" +
            "ggg-  ABCDEFFGH#hhb" +
            "ggg-       FFIJ#hhb" +
            "ggg#       KLMJ#hhb" +
            "ggg#NNNNOOOPQMJ#hhb" +
            "ggg#NNNNOOOP*RS#hhb" +
            "ggg#TTTTTUVW**X#hhb" +
            "ggg#YZ12222W3**#hhb" +
            "ggg#YZ12222W34*#iib" +
            "jjj#YZ155555367#klb" +
            "jjj#############mmb" +
            "jjjnooooooooooppppb" +
            "jjjqooooooooooppppb" +
            "       rrrssssppppb" +
            "ttttttuvvvvvvvwwwwx" },

        /* Translators: puzzle name */
        {   N_("Pelopones"), /* group */ 2,
            /* width and height */ 9, 8,
            "#########" +
            "#abbb***#" +
            "#abbb*c*#" +
            "#adeefgg#" +
            "#  eefhh#" +
            "#... ihh#" +
            "#. . ihh#" +
            "#########" },

        /* Translators: puzzle name */
        {   N_("Transeuropa"), /* group */ 2,
            /* width and height */ 15, 8,
            "    ###########" +
            "    -AAAAABBCC#" +
            "    -   DEFGHI#" +
            "    #   DEFGJI#" +
            "    #   KEFGLI#" +
            "    #   KEFG*I#" +
            "  . #   MM****#" +
            "....###########" },

        /* Translators: puzzle name */
        {   N_("Lodzianka"), /* group */ 2,
            /* width and height */ 9, 7,
            "#########" +
            "#**abbcc#" +
            "#**abbdd#" +
            "#eefgh  #" +
            "#iiijk..#" +
            "#iiijk..#" +
            "#########" },

        /* Translators: puzzle name */
        {   N_("Polonaise"), /* group */ 2,
            /* width and height */ 7, 7,
            "#######" +
            "#aab**#" +
            "#aabc*#" +
            "#defgg#" +
            "#..fhh#" +
            "# .ihh#" +
            "#######" },

        /* Translators: puzzle name */
        {   N_("Baltic Sea"), /* group */ 2,
            /* width and height */ 6, 8,
            "######" +
            "#.abc#" +
            "#.dec#" +
            "#fggc#" +
            "#fhhi#" +
            "#fjk*#" +
            "#flk*#" +
            "######" },

        /* Translators: puzzle name */
        {   N_("American Pie"), /* group */ 2,
            /* width and height */ 10, 12,
            "##########" +
            "#a*bcdefg#" +
            "#**bhhhhg#" +
            "#*iijjkkg#" +
            "#liimnoop#" +
            "#qiirrr  #" +
            "#qstuvv  #" +
            "#qwwxvv  #" +
            "######--##" +
            "         ." +
            "        .." +
            "        . " },

        /* Translators: puzzle name */
        {   N_("Traffic Jam"), /* group */ 2,
            /* width and height */ 10, 7,
            "########  " +
            "#** ffi#  " +
            "#** fgh#  " +
            "#aacehh#  " +
            "#bbdjlm-  " +
            "#bddklm-.." +
            "########.." },

        /* Translators: puzzle name */
        {   N_("Sunshine"), /* group */ 2,
            /* width and height */ 17, 22,
            "       ...       " +
            "      .. ..      " +
            "      .   .      " +
            "      .. ..      " +
            "       ...       " +
            "######-----######" +
            "#hh0iilltmmpp;qq#" +
            "#hh,iill mmpp:qq#" +
            "#2y{45v s w89x/z#" +
            "#jj6kkaa nnoo<rr#" +
            "#jj7kkaaunnoo>rr#" +
            "#33333TTJWW11111#" +
            "#33333TTJWW11111#" +
            "#33333GG HH11111#" +
            "#33333YYIgg11111#" +
            "#33333YYIgg11111#" +
            "#ddFeeA***BffOZZ#" +
            "#ddFee** **ffOZZ#" +
            "#MMKQQ*   *PPS^^#" +
            "#VVLXX** **bbRcc#" +
            "#VVLXXD***EbbRcc#" +
            "#################" }
    };

    private const GLib.ActionEntry win_actions [] =
    {
        { "show-scores",        show_scores         },
        { "change-puzzle",      change_puzzle_cb    },
        { "prev-pack",          prev_pack_cb        },
        { "next-pack",          next_pack_cb        },
        { "prev-puzzle",        prev_puzzle_cb      },
        { "next-puzzle",        next_puzzle_cb      },
        { "start-game",         start_puzzle_cb     },
        { "toggle-game-menu",   toggle_game_menu_cb },

        { "help",               help_cb             },
        { "about",              about_cb            }
    };

    private static string normalize_map_name (string name)
    {
        /* ascii_down (), not down (): in Turkish, “I” would become a dotless “ı” */
        return name.ascii_down ().replace (" ", "-");
    }

    class construct
    {
        score_categories = new Gee.ArrayList<Games.Scores.Category> ();
        for (uint8 i = 0; i < levels.length; i++)
        {
            score_categories.add (new Games.Scores.Category (normalize_map_name (levels [i].name),
                                                             _(levels [i].name)));
        }

        typeof (PuzzleView).ensure ();
    }

    private Games.Scores.Category? category_request (string key)
    {
        for (uint8 i = 0; i < levels.length; i++)
        {
            if (key == normalize_map_name (levels [i].name))
                return score_categories [i];
        }
        return null;
    }

    internal KlotskiWindow (Adw.Application application)
    {
        Object (application: application);
    }

    construct
    {
        settings = new GLib.Settings (APP_ID);
        settings.bind ("window-width",        this, "default-width",  SettingsBindFlags.DEFAULT);
        settings.bind ("window-height",       this, "default-height", SettingsBindFlags.DEFAULT);
        settings.bind ("window-is-maximized", this, "maximized",      SettingsBindFlags.DEFAULT);

        add_action_entries (win_actions, this);
        lookup_non_nullable_action ("prev-pack",        out prev_pack);
        lookup_non_nullable_action ("next-pack",        out next_pack);
        lookup_non_nullable_action ("prev-puzzle",      out prev_puzzle);
        lookup_non_nullable_action ("next-puzzle",      out next_puzzle);
        lookup_non_nullable_action ("start-game",       out start_game);
        lookup_non_nullable_action ("toggle-game-menu", out toggle_game_menu);

        scores_context = new Games.Scores.Context (
            APP_ID,
             /* Translators: in the Scores dialog, label indicating for which puzzle the best scores are displayed */
             _("Puzzle"),
             this,
             category_request,
             Games.Scores.Style.POINTS_LESS_IS_BETTER,
             APP_ID);

        init_puzzles_lists ();
        init_popover_keyboard ();

        view = new PuzzleView ();
        view.hexpand = true;
        view.vexpand = true;
        main_box.append (view);

        load_solved_state ();

        current_level = settings.get_int (KEY_LEVEL).clamp (0, levels.length - 1);
        puzzles_popover.show.connect (() => update_popover (true));
        update_popover (true);

        start_puzzle ();
    }

    private void lookup_non_nullable_action (string name, out SimpleAction action)
    {
        GLib.Action? nullable_action = lookup_action (name);
        if (nullable_action == null)
            assert_not_reached ();
        action = (SimpleAction) (!) nullable_action;
    }

    protected override bool close_request ()
    {
        settings.set_int (KEY_LEVEL, current_level);
        return base.close_request ();
    }

    /*\
    * * Puzzles lists
    \*/

    private ListBox get_listbox (int pack)
    {
        switch (pack)
        {
            case 0: return listbox_huarong;
            case 1: return listbox_challenge;
            case 2: return listbox_skill;
            default: assert_not_reached ();
        }
    }

    private void init_puzzles_lists ()
    {
        puzzles_rows = new ListBoxRow [levels.length];
        solved_images = new Image [levels.length];

        for (uint8 i = 0; i < levels.length; i++)
        {
            Box box = new Box (Orientation.HORIZONTAL, 12);
            Label label = new Label (_(levels [i].name));
            label.xalign = 0.0f;
            label.hexpand = true;
            label.ellipsize = Pango.EllipsizeMode.END;
            box.append (label);

            Image image = new Image.from_icon_name ("object-select-symbolic");
            image.add_css_class ("solved");
            image.visible = false;
            /* Translators: accessible description of the mark shown next to a solved puzzle, in the Change Puzzle popover */
            image.update_property (Gtk.AccessibleProperty.LABEL, _("Solved"), -1);
            box.append (image);

            ListBoxRow row = new ListBoxRow ();
            row.child = box;
            row.set_data<int> ("level", i);

            get_listbox (levels [i].group).append (row);
            puzzles_rows [i] = row;
            solved_images [i] = image;
        }

        for (uint8 pack = 0; pack < N_PACKS; pack++)
        {
            ListBox listbox = get_listbox (pack);
            listbox.selection_mode = SelectionMode.SINGLE;
            listbox.activate_on_single_click = true;
            listbox.row_activated.connect (level_cb);
        }
    }

    private void level_cb (ListBox listbox, ListBoxRow row)
    {
        if (updating_selection)
            return;
        int requested_level = row.get_data<int> ("level");
        if (requested_level < 0 || requested_level >= levels.length)
            return;

        current_level = requested_level;
        update_buttons_state ();
        start_puzzle ();
        puzzles_popover.popdown ();
    }

    private void init_popover_keyboard ()
    {
        /* Up and Down change the puzzle, Page Up and Page Down the pack; only in the popover */
        ShortcutController controller = new ShortcutController ();
        controller.propagation_phase = PropagationPhase.CAPTURE;
        controller.add_shortcut (new Shortcut (ShortcutTrigger.parse_string ("Up"),        new NamedAction ("win.prev-puzzle")));
        controller.add_shortcut (new Shortcut (ShortcutTrigger.parse_string ("Down"),      new NamedAction ("win.next-puzzle")));
        controller.add_shortcut (new Shortcut (ShortcutTrigger.parse_string ("Page_Up"),   new NamedAction ("win.prev-pack")));
        controller.add_shortcut (new Shortcut (ShortcutTrigger.parse_string ("Page_Down"), new NamedAction ("win.next-pack")));
        puzzles_popover.add_controller (controller);
    }

    /*\
    * * Popover’s buttons callbacks
    \*/

    private void change_puzzle_cb ()
    {
        if (puzzles_popover.visible)
            puzzles_popover.popdown ();
        else
            puzzles_menubutton.popup ();
    }

    private void toggle_game_menu_cb ()
    {
        if (!game_menubutton.sensitive)
            return;
        if (game_menubutton.active)
            game_menubutton.popdown ();
        else
            game_menubutton.popup ();
    }

    private void prev_pack_cb ()
    {
        if (!puzzles_popover.visible || current_pack <= 0)
            return;
        current_pack--;
        update_popover (false);
    }

    private void next_pack_cb ()
    {
        if (!puzzles_popover.visible || current_pack >= N_PACKS - 1)
            return;
        current_pack++;
        update_popover (false);
    }

    private void prev_puzzle_cb ()
    {
        if (!puzzles_popover.visible)
            return;
        if (levels [current_level].group == current_pack)
        {
            if (current_level <= 0)
                return;
            current_level--;
        }
        else
        {
            int tmp_level;
            for (tmp_level = levels.length - 1; tmp_level >= 0; tmp_level--)
                if (levels [tmp_level].group == current_pack)
                    break;
            current_level = tmp_level;
        }
        update_popover (true);
        start_puzzle ();
    }

    private void next_puzzle_cb ()
    {
        if (!puzzles_popover.visible)
            return;
        if (levels [current_level].group == current_pack)
        {
            if (current_level >= levels.length - 1)
                return;
            current_level++;
        }
        else
        {
            int tmp_level;
            for (tmp_level = 0; tmp_level < levels.length; tmp_level++)
                if (levels [tmp_level].group == current_pack)
                    break;
            current_level = tmp_level;
        }
        update_popover (true);
        start_puzzle ();
    }

    private void start_puzzle_cb ()
    {
        start_puzzle ();
        puzzles_popover.popdown ();
    }

    /*\
    * * Update popover
    \*/

    private void update_popover (bool make_current)
    {
        int current_level_pack = levels [current_level].group;

        if (make_current)
            current_pack = current_level_pack;

        /* select or not a level */
        updating_selection = true;
        for (uint8 pack = 0; pack < N_PACKS; pack++)
            get_listbox (pack).unselect_all ();
        if (current_pack == current_level_pack)
        {
            ListBoxRow row = puzzles_rows [current_level];
            get_listbox (current_pack).select_row (row);
            if (puzzles_popover.visible)
                row.grab_focus ();
        }
        updating_selection = false;

        update_buttons_state ();

        /* update stacks */
        stack_packs.visible_child_name = PACK_NAMES [current_pack];
        stack_puzzles.visible_child_name = PACK_NAMES [current_pack];
    }

    private void update_buttons_state ()
    {
        prev_pack.set_enabled (current_pack > 0);
        next_pack.set_enabled (current_pack < N_PACKS - 1);

        prev_puzzle.set_enabled (current_level > 0);
        next_puzzle.set_enabled (current_level < levels.length - 1);
    }

    /*\
    * * Creating and starting game
    \*/

    private void start_puzzle ()
    {
        window_title.title = _(levels [current_level].name);
        window_title.subtitle = "";
        if (puzzle_init_done)
            SignalHandler.disconnect_by_func (puzzle, (void*) puzzle_moved_cb, this);
        puzzle = new Puzzle (levels [current_level].width, levels [current_level].height, levels [current_level].data);
        puzzle_init_done = true;
        completed_notified = false;
        puzzle.moved.connect (puzzle_moved_cb);
        view.puzzle = puzzle;
        settings.set_int (KEY_LEVEL, current_level);

        update_moves_label ();
        game_menubutton.popdown ();
        start_game.set_enabled (false);
        toggle_game_menu.set_enabled (false);
        game_menubutton.sensitive = false;
    }

    private void puzzle_moved_cb ()
    {
        update_moves_label ();
    }

    private void update_moves_label ()
    {
        start_game.set_enabled (true);
        toggle_game_menu.set_enabled (true);
        game_menubutton.sensitive = true;
        game_menubutton.set_label (puzzle.moves.to_string ());
        if (puzzle.game_over () && !completed_notified)
        {
            completed_notified = true;
            /* Translators: headerbar title, when the puzzle is solved */
            string completed = _("Level completed.");
            window_title.subtitle = completed;
            Adw.Toast toast = new Adw.Toast (completed);
            toast.priority = Adw.ToastPriority.HIGH;
            toast_overlay.add_toast (toast);
            game_score ();
        }
    }

    /*\
    * * Scores
    \*/

    private static string get_levels_filename ()
    {
        return Path.build_filename (Environment.get_user_data_dir (), "claude-klotski", "levels");
    }

    private void game_score ()
    {
        /* Level is complete */
        string key = get_level_key (current_level);
        KeyFile keyfile = new KeyFile ();
        string filename = get_levels_filename ();

        try
        {
            keyfile.load_from_file (filename, KeyFileFlags.NONE);
        }
        catch (Error e)
        {
        }

        keyfile.set_boolean (key, "solved", true);

        try
        {
            DirUtils.create_with_parents (Path.get_dirname (filename), 0755);
            FileUtils.set_contents (filename, keyfile.to_data ());
        }
        catch (Error e)
        {
            warning ("Failed to save solved state: %s", e.message);
        }

        puzzle_solved (current_level, true);

        scores_context.add_score.begin (puzzle.moves,
                                        score_categories [current_level],
                                        null,
                                        (object, result) => {
                try
                {
                    scores_context.add_score.end (result);
                }
                catch (Error e)
                {
                    warning ("Failed to add score: %s", e.message);
                }
            });
    }

    private void show_scores ()
    {
        scores_context.present_dialog ();
    }

    private string get_level_key (int level_number)
    {
        /* Calculate the CRC of the level data */
        uint32 result = 0xFFFFFFFFu;
        string data = levels [level_number].data;
        for (uint i = 0; data [i] != '\0'; i++)
        {
            char octet = data [i];
            for (uint8 j = 0; j < 8; j++)
            {
                if (((octet >> 7) ^ (result >> 31)) != 0)
                    result = (result << 1) ^ 0x04c11db7;
                else
                    result = (result << 1);
                result &= 0xFFFFFFFFu;
                octet <<= 1;
            }
        }

        return "%08X".printf (~result);
    }

    private void load_solved_state ()
    {
        KeyFile keyfile = new KeyFile ();
        try
        {
            keyfile.load_from_file (get_levels_filename (), KeyFileFlags.NONE);
        }
        catch (Error e)
        {
        }

        for (uint8 i = 0; i < levels.length; i++)
        {
            string key = get_level_key (i);
            bool is_solved = false;
            try
            {
                is_solved = keyfile.get_boolean (key, "solved");
            }
            catch (Error e)
            {
            }

            puzzle_solved (i, is_solved);
        }
    }

    private void puzzle_solved (int level, bool solved)
    {
        solved_images [level].visible = solved;
    }

    /*\
    * * help and about
    \*/

    private void help_cb ()
    {
        /* The help: URI is handled by the desktop, out of the Flatpak sandbox: other desktops than GNOME
         * (KDE for example) do not open it, and even Yelp cannot see the help installed in the sandbox.
         * The GNOME runtime ships Yelp, so start it from inside, where the help is installed. */
        string? yelp = Environment.find_program_in_path ("yelp");
        if (yelp == null)
        {
            warning ("Failed to show help: Yelp is not installed");
            return;
        }
        try
        {
            new Subprocess.newv ({ (!) yelp, "help:claude-klotski" }, SubprocessFlags.NONE);
        }
        catch (Error e)
        {
            warning ("Failed to show help: %s", e.message);
        }
    }

    private void about_cb ()
    {
        Adw.AboutDialog about = new Adw.AboutDialog ();
        about.application_name = Klotski.PROGRAM_NAME;
        about.application_icon = APP_ID;
        about.developer_name = "Sabri Ünal";
        about.version = VERSION;
        /* Translators: small description of the game, seen in the About dialog */
        about.comments = _("Sliding block puzzles");
        about.developers = {
        /* Translators: text crediting an author, in the about dialog */
            _("Lars Rydlinge (original author)"),
        /* Translators: text crediting an author, in the about dialog */
            _("Robert Ancell (port to vala)"),
        /* Translators: text crediting an author, in the about dialog */
            _("John Cheetham (port to vala)"),
            "Sabri Ünal"
        };
        /* Translators: text crediting a documenter, in the about dialog */
        about.documenters = { _("Andrew Sobala") };
        about.copyright =
            /* Translators: text crediting a maintainer, seen in the About dialog */
            _("Copyright \xc2\xa9 1999-2008 – Lars Rydlinge") + "\n" +
            /* Translators: text crediting a maintainer, seen in the About dialog; the %u are replaced with the years of start and end */
            _("Copyright \xc2\xa9 %u-%u – Michael Catanzaro").printf (2014, 2016) + "\n" +
            /* Translators: text crediting a maintainer, seen in the About dialog; the %u are replaced with the years of start and end */
            _("Copyright \xc2\xa9 %u-%u – Arnaud Bonatti").printf (2015, 2020) + "\n" +
            "Copyright © 2026 Sabri Ünal";
        /* Translators: about dialog text; this string should be replaced by a text crediting yourselves and your translation team, or should be left empty. Do not translate literally! */
        about.translator_credits = _("translator-credits");
        about.license_type = License.GPL_3_0;
        about.website = "https://github.com/sabriunal/claude-klotski";
        about.issue_url = "https://github.com/sabriunal/claude-klotski/issues";
        about.present (this);
    }
}
