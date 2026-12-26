extends Node
## Every number that changes how the game feels. Change one, press F5, feel it.

@export_group("Robot")
@export var hop_time := 0.10 ## Seconds one hop takes. Smaller = faster robot.
@export var hearts := 3 ## Hearts you start with, also after a checkpoint.
@export var max_hearts := 5 ## The most hearts you can have.
@export var heal := 1 ## Hearts you get back when you finish a stage.
@export var safe_time := 1.2 ## Seconds you cannot be hit after a hit.
@export var robot_size := 2.0 ## How big the hero is. 1 = one tile tall.

@export_group("Boss (one number per stage)")
@export var zaps_needed: Array[int] = [6, 7, 8, 8, 9, 10, 10, 12] ## Sparks to finish each stage.
@export var warn_time: Array[float] = [1.15, 0.98, 0.80, 0.64, 0.54, 0.49, 0.46, 0.44] ## Seconds of amber warning. Smaller = harder.
@export var rest_time: Array[float] = [1.70, 1.50, 1.25, 1.05, 0.90, 0.85, 0.80, 0.75] ## Quiet seconds after an attack is completely over. Smaller = harder.
@export var cube_speed: Array[float] = [4.8, 5.8, 7.2, 8.5, 9.6, 10.2, 10.9, 11.5] ## Speed of saws and fire walls in tiles per second.
@export var gear_time := 1.33 ## Seconds for one flip of a bouncing gear in stage 1.
@export var gear_speed_up := 1.25 ## How much faster the gears flip in the last stage. 1.25 = 25% faster.
@export var block_hits := 3 ## How many times you ram a gear barrier to break it.
@export var block_life := 3 ## How many attacks a gear barrier stays.
@export var crusher_time := 4.0 ## Seconds a crushing gear stays stuck in the floor.
@export var wave_time := 0.6 ## Extra seconds of warning before a fire wave comes.
@export var sweep_speed := 16.5 ## How fast the giant arm sweeps, in tiles per second. It gets a bit faster each stage.
@export var wave_gap := 2 ## How many lanes wide the only gap in a fire wave is.
@export var wave_reach := 3 ## The gap is never more hops away from you than this.
@export var saw_gap := 0.55 ## Seconds between two pairs of saws. Smaller = harder.
@export var saw_turns := 1 ## How many times a saw turns around to hunt you.
@export var saw_speed := 1.05 ## How fast the saws are. Bigger = faster.
@export var saw_speed_up := 1.2 ## How much faster they are in the last stage than in stage 3. 1.2 = 20% faster.
@export var saw_last_warn := 0.65 ## Seconds of warning before a saw comes, in the last stage.
@export var laser_speed := 0.675 ## Speed of the laser eyes that chase you. 1 = the very first speed.
@export var ring_time := 1.5 ## Time before each ring of the fist slam hits. Bigger = easier.
@export var half_wipes := 4 ## How many half wipes in a row in the last stage.
@export var hit_time := 0.07 ## Seconds a red tile can hurt you.
@export var fade_time := 0.05 ## Seconds a red tile takes to vanish after that. It cannot hurt you then.

@export_group("Fire and other hazards that build up")
@export var fire_stage := 1 ## The first stage with fire. 0 = stage 1, 1 = stage 2.
@export var fire_every := Vector2(6.5, 3.4) ## Seconds between them: in the first stage, and in the last.
@export var fire_time := 5.0 ## Seconds a fire keeps burning.

@export_group("Arena")
@export var start_size := Vector2i(8, 5) ## Tiles in stage 1. Every stage adds 1 to both.

@export_group("Sparks")
@export var spark_delay := 0.45 ## Seconds before the next spark appears.
@export var spark_distance := 5 ## A new spark is at least this many hops away.

@export_group("Feel")
@export var shake := 1.0 ## Screen shake. 0 = off.
@export var music_db := -13.0 ## Music loudness. Lower = quieter.
@export var sfx_db := -5.0 ## Sound effect loudness.
