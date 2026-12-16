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

private class PuzzleView : Gtk.Widget
{
    private const int SPACE_OFFSET = 4;
    private const int SPACE_PADDING = 5;
    private const int THEME_OVERLAY_SIZE = 8;
    private const int THEME_TILE_SEGMENTS = 27;
    private const int THEME_TILE_CENTER = 14;
    private const int THEME_TILE_SIZE = 34;

    private int render_size = 0;
    private int render_scale = 0;

    private uint8 piece_x = 0;
    private uint8 piece_y = 0;
    private bool piece_unmoved = false;

    private char _piece_id = '\0';
    private char piece_id
    {
        get { return _piece_id; }
        set { _piece_id = value; queue_draw (); update_cursor (); }
    }

    private char last_piece_id = '\0';

    private double kx = 0;
    private double ky = 0;

    private Rsvg.Handle tiles_handle;
    private Cairo.ImageSurface? surface = null;

    private bool puzzle_init_done = false;
    private Puzzle _puzzle;
    internal Puzzle puzzle
    {
        private  get { if (!puzzle_init_done) assert_not_reached (); return _puzzle; }
        internal set
        {
            if (puzzle_init_done)
                SignalHandler.disconnect_by_func (_puzzle, (void*) queue_draw, this);
            _puzzle = value;
            _puzzle.changed.connect (queue_draw);
            puzzle_init_done = true;
            piece_x = 0;
            piece_y = 0;
            piece_unmoved = false;
            piece_id = '\0';
            last_piece_id = '\0';
            queue_draw ();
        }
    }

    class construct
    {
        set_css_name ("puzzleview");
    }

    construct
    {
        init_mouse ();

        set_size_request (250, 250);    // probably too small, but window requests more anyway
        focusable = true;
        overflow = Gtk.Overflow.HIDDEN;

        load_image ();
    }

    private int tile_size
    {
        get
        {
            int s = int.min ((get_width () - SPACE_PADDING) / puzzle.width, (get_height () - SPACE_PADDING) / puzzle.height);
            /* SVG theme renders best when tile size is multiple of 2 */
            if (s % 2 != 0)
                s--;
            return int.max (s, 2);
        }
    }

    private void load_image ()
    {
        File image_file = File.new_for_uri ("resource:///io/github/sabriunal/claude-klotski/assets.svg");

        try
        {
            tiles_handle = new Rsvg.Handle.from_gfile_sync (image_file, FLAGS_NONE);
        }
        catch (Error e)
        {
            stderr.printf ("%s %s\n", "Error in puzzle-view.vala load image:", e.message);
            Posix.exit (Posix.EXIT_FAILURE);
        }
    }

    private void update_surface ()
    {
        int scale = get_scale_factor ();
        if (tile_size == render_size && scale == render_scale && surface != null)
            return;

        int height = tile_size * 2;
        int width = tile_size * THEME_TILE_SEGMENTS;

        Cairo.ImageSurface new_surface = new Cairo.ImageSurface (Cairo.Format.ARGB32, width * scale, height * scale);
        new_surface.set_device_scale (scale, scale);
        Cairo.Context c = new Cairo.Context (new_surface);

        try
        {
            tiles_handle.render_document (c, Rsvg.Rectangle () { x = 0, y = 0, width = width, height = height });
        }
        catch (Error e)
        {
            warning ("Failed to render the tiles: %s", e.message);
        }

        surface = new_surface;
        render_size = tile_size;
        render_scale = scale;
    }

    protected override void snapshot (Gtk.Snapshot snapshot)
    {
        if (!puzzle_init_done)
            return;

        int width = get_width ();
        int height = get_height ();
        if (width <= 0 || height <= 0)
            return;

        update_surface ();

        Graphene.Rect bounds = Graphene.Rect ();
        bounds.init (0, 0, width, height);
        Cairo.Context cr = snapshot.append_cairo (bounds);

        Gdk.RGBA fg = get_color ();

        Gdk.cairo_set_source_rgba (cr, fg);
        cr.set_line_width (1.0);

        double kwidth  = puzzle.width  * tile_size + SPACE_PADDING - 2.0;
        double kheight = puzzle.height * tile_size + SPACE_PADDING - 2.0;
        kx = Math.floor ((width  - kwidth)  / 2.0) + 0.5;
        ky = Math.floor ((height - kheight) / 2.0) + 0.5;

        cr.rectangle (kx, ky, kwidth, kheight);
        cr.stroke ();

        for (uint8 y = 0; y < puzzle.height; y++)
            for (uint8 x = 0; x < puzzle.width; x++)
            {
                draw_square (cr, x, y, kx, ky);

                if (piece_id == puzzle.get_piece_id (puzzle.map, x, y))
                {
                    Gdk.cairo_set_source_rgba (cr, {1.0f, 1.0f, 1.0f, 0.2f});
                    cr.rectangle (x*tile_size + kx, y*tile_size + ky, tile_size, tile_size);
                    cr.fill ();
                }
            }
    }

    private void draw_square (Cairo.Context cr, uint8 x, uint8 y, double kx, double ky)
    {
        Gdk.Rectangle rect = Gdk.Rectangle ();
        rect.x = x * tile_size + SPACE_OFFSET + (int) kx - 1;
        rect.y = y * tile_size + SPACE_OFFSET + (int) ky - 1;
        rect.width = tile_size;
        rect.height = tile_size;

        if (surface == null)
            return;

        if (puzzle.get_piece_id (puzzle.map, x, y) != ' ')
        {
            Gdk.cairo_rectangle (cr, rect);
            cr.set_source_surface ((!) surface, rect.x - puzzle.get_piece_nr (x, y) * tile_size, rect.y - tile_size / 2);
            cr.fill ();
        }

        if (puzzle.get_piece_id (puzzle.map, x, y) == '*')
        {
            uint8 tile_value = 22;  // pyramid; only the center will be used, for marking the red donkey
            if (puzzle.get_piece_id (puzzle.orig_map, x, y) == '.')
                tile_value = 20;    // if at the final place, just use the green dots as usual

            int overlay_size = THEME_OVERLAY_SIZE * tile_size / THEME_TILE_SIZE;
            int overlay_offset = THEME_TILE_CENTER * tile_size / THEME_TILE_SIZE - overlay_size / 2;

            cr.rectangle (rect.x + overlay_offset, rect.y + overlay_offset,
                          overlay_size, overlay_size);

            cr.set_source_surface ((!) surface, rect.x - tile_value * tile_size, rect.y - tile_size / 2);
            cr.fill ();
        }
    }

    /*\
    * * mouse user actions
    \*/

    private double drag_start_x = 0.0;
    private double drag_start_y = 0.0;
    private double hover_x = -1.0;
    private double hover_y = -1.0;

    private void init_mouse ()  // called on construct
    {
        Gtk.EventControllerMotion motion_controller = new Gtk.EventControllerMotion ();
        motion_controller.motion.connect ((x, y) => {
                hover_x = x;
                hover_y = y;
                on_motion (x, y);
                update_cursor ();
            });
        motion_controller.leave.connect (() => {
                hover_x = -1.0;
                hover_y = -1.0;
                update_cursor ();
            });
        add_controller (motion_controller);

        /* press and release; drag updates also feed the motion, for touchscreens */
        Gtk.GestureDrag drag_controller = new Gtk.GestureDrag ();
        drag_controller.button = Gdk.BUTTON_PRIMARY;
        drag_controller.drag_begin.connect ((x, y) => {
                drag_start_x = x;
                drag_start_y = y;
                on_click (x, y);
            });
        drag_controller.drag_update.connect ((offset_x, offset_y) => {
                on_motion (drag_start_x + offset_x, drag_start_y + offset_y);
            });
        drag_controller.drag_end.connect ((offset_x, offset_y) => {
                on_release ();
            });
        add_controller (drag_controller);
    }

    private bool get_cell (double event_x, double event_y, out int cell_x, out int cell_y)
    {
        cell_x = (int) Math.floor ((event_x - kx) / tile_size);
        cell_y = (int) Math.floor ((event_y - ky) / tile_size);
        return cell_x >= 0 && cell_x < (int) puzzle.width
            && cell_y >= 0 && cell_y < (int) puzzle.height;
    }

    private void update_cursor ()
    {
        if (!puzzle_init_done)
            return;
        string? cursor_name = null;
        if (piece_id != '\0')
            cursor_name = "grabbing";
        else if (!puzzle.game_over () && hover_x >= 0.0)
        {
            int x, y;
            if (get_cell (hover_x, hover_y, out x, out y)
             && puzzle.can_be_moved (puzzle.get_piece_id (puzzle.map, (uint8) x, (uint8) y)))
                cursor_name = "grab";
        }
        set_cursor_from_name (cursor_name);
    }

    internal void on_click (double event_x, double event_y)
    {
        grab_focus ();
        if (puzzle.game_over ())
            return;

        int new_piece_x, new_piece_y;
        if (!get_cell (event_x, event_y, out new_piece_x, out new_piece_y))
            return;
        piece_x = (uint8) new_piece_x;
        piece_y = (uint8) new_piece_y;
        char new_piece_id = puzzle.get_piece_id (puzzle.map, piece_x, piece_y);

        bool already_moving = piece_id != '\0';
        if (already_moving && piece_unmoved)
        {
            piece_id = '\0';
            return;
        }
        if (Puzzle.is_static_tile (new_piece_id) || new_piece_id == piece_id)
            return;

        if (already_moving)
        {
            validate_move ();
            if (!puzzle.can_be_moved (new_piece_id))
                return;
        }

        piece_unmoved = true;
        piece_id = new_piece_id;
        puzzle.move_map = puzzle.map;
    }

    internal void on_release ()
    {
        if (piece_id != '\0')
            validate_move ();
    }

    private void validate_move ()
    {
        if (piece_unmoved)
            return;

        if (!Puzzle.is_static_tile (piece_id) && puzzle.mapcmp (puzzle.move_map, puzzle.map))
        {
            if (last_piece_id == '\0' || last_piece_id != piece_id)
            {
                puzzle.undomove_map = puzzle.lastmove_map;
                if (puzzle.moves < 10000 /* or up to uint16.MAX */)
                    puzzle.moves++;
            }

            if (puzzle.moves > 0 && !puzzle.mapcmp (puzzle.undomove_map, puzzle.map))
            {
                puzzle.moves--;
                last_piece_id = '\0';
            }
            else
                last_piece_id = piece_id;

            puzzle.lastmove_map = puzzle.map;

            puzzle.moved ();
        }
        piece_id = '\0';
    }

    internal void on_motion (double event_x, double event_y)
    {
        if (piece_id == '\0')
            return;

        int new_piece_x = (int) Math.floor ((event_x - kx) / tile_size);
        int new_piece_y = (int) Math.floor ((event_y - ky) / tile_size);
        if (new_piece_x < 0 || new_piece_x >= (int) puzzle.width
         || new_piece_y < 0 || new_piece_y >= (int) puzzle.height)
            return;

        /* a fast pointer can skip cells; move the piece one cell at a time towards the pointer */
        while (new_piece_x != piece_x || new_piece_y != piece_y)
        {
            int step_x = piece_x, step_y = piece_y;
            if (new_piece_x != piece_x)
                step_x += new_piece_x > piece_x ? 1 : -1;
            else
                step_y += new_piece_y > piece_y ? 1 : -1;

            if (!puzzle.move_piece (piece_id, piece_x, piece_y, (uint8) step_x, (uint8) step_y))
                break;

            piece_unmoved = false;
            piece_x = (uint8) step_x;
            piece_y = (uint8) step_y;
        }
    }
}
