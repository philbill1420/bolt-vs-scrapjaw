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
@export var warn_time: Array[float] = [0.74, 0.67, 0.61, 0.56, 0.52, 0.49, 0.46, 0.44] ## Seconds of amber warning. Smaller = harder.
@export var rest_time: Array[float] = [1.10, 1.05, 1.00, 0.95, 0.90, 0.85, 0.80, 0.75] ## Quiet seconds after an attack is completely over. Smaller = harder.
@export var cube_speed: Array[float] = [7.0, 7.6, 8.3, 8.9, 9.6, 10.2, 10.9, 11.5] ## Scrap block speed in tiles per second.
@export var laser_speed := 0.9 ## Speed of the laser eyes that chase you. 1 = the old speed.
@export var half_wipes := 4 ## How many half wipes in a row in the last stage.
@export var hit_time := 0.07 ## Seconds a red tile can hurt you.
@export var fade_time := 0.05 ## Seconds a red tile takes to vanish after that. It cannot hurt you then.

@export_group("Arena")
@export var start_size := Vector2i(8, 5) ## Tiles in stage 1. Every stage adds 1 to both.

@export_group("Sparks")
@export var spark_delay := 0.45 ## Seconds before the next spark appears.
@export var spark_distance := 5 ## A new spark is at least this many hops away.

@export_group("Feel")
@export var shake := 1.0 ## Screen shake. 0 = off.
@export var music_db := -13.0 ## Music loudness. Lower = quieter.
@export var sfx_db := -5.0 ## Sound effect loudness.
