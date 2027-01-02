/* A splash that is freed while it is on the screen must not be drawn again.
 *
 * `plymouth quit --retain-splash`, which is how the login screen takes over,
 * frees the splash without hiding it first. Its frame timer used to stay in the
 * event loop, and one more frame could be drawn out of freed memory.
 * Run with MALLOC_PERTURB_ set: that overwrites freed memory, so that the fault
 * shows every time and not once in a while. */
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

#include "ply-boot-splash.h"
#include "ply-buffer.h"
#include "ply-event-loop.h"

static void
stop (void             *user_data,
      ply_event_loop_t *loop)
{
        ply_event_loop_exit (loop, 0);
}

int
main (int    argc,
      char **argv)
{
        ply_event_loop_t *loop = ply_event_loop_new ();
        ply_buffer_t *messages = ply_buffer_new ();
        ply_boot_splash_t *splash;

        if (argc != 3) {
                fprintf (stderr, "usage: %s THEME_FILE PLUGIN_FOLDER/\n", argv[0]);
                return 2;
        }

        splash = ply_boot_splash_new (argv[1], argv[2], messages);
        if (!ply_boot_splash_load (splash)) {
                fprintf (stderr, "the theme can't be loaded\n");
                return 2;
        }
        ply_boot_splash_attach_to_event_loop (splash, loop);
        if (!ply_boot_splash_show (splash, PLY_BOOT_SPLASH_MODE_BOOT_UP)) {
                fprintf (stderr, "the theme can't be shown\n");
                return 2;
        }

        ply_boot_splash_free (splash);

        ply_event_loop_watch_for_timeout (loop, 0.5, stop, NULL);
        ply_event_loop_run (loop);
        puts ("nothing was drawn after the splash was freed");
        return 0;
}
