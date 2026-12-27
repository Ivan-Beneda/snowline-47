# Behind the last tram

The village has gone dark. The last tram can take a replacement beacon up the mountain, but the four people along the line all need a favour. Each stop hands the player one new decision. The view and the input change, while the same five marks on the ticket keep track of the journey.

## A decision with consequences

Jaro offers better brakes or a second motor. With the brakes he wants a clean stop. With the motor he expects to arrive in 43 seconds or less. Either decision continues to affect the remaining sections. The earlier, quieter run takes a little longer. The faster departure makes a manual stop more demanding.

| Passenger | First option | Second option |
| --- | --- | --- |
| Jaro | Stop inside the band. Increase maximum deceleration from 3.03 to 3.58 m/s². | Stop within 43 seconds. Raise the power coefficient from 2.19 to 2.56. |
| Ela | Deliver two letters. The bell window grows from 9 to 12 metres on either side of a post. | Stop with at least 75% comfort. Padded seats reduce the comfort penalty from excess speed. |
| Milan | Stop with at least 45% accuracy. The stopping tolerance grows from 3.2 to 4.8 metres on either side. | Deliver at least one letter and retain at least 65% comfort. |
| Nora | Stop with at least 82% comfort. | Ring for both night crews. |

A delivery can succeed even on a missed stop. A backup from the station master clears the track after an overshoot. The report still shows what went wrong. It costs the player their accuracy and stopping points and may cost the promise.

At the summit, the last choice points the beam towards the village or the clouds. Three stamps and three fulfilled promises unlock a different outcome for each direction. All four conclusions are reachable. [Read the two sets of dialogue](../Game/book.gd), including spoilers.

## The descent

Once Nora lights the beacon, [Valley lights](valley-lights.md) reuses the four sections in reverse. The battery and coded-bell jobs both require a stop in the zone. The ascent has four conclusions and the optional return has four of its own.

## The day shift

[Red Switch](red-switch.md) takes a second car to four working sidings. The promised item, the item actually delivered and the signal test affect different parts of the result. A passenger may notice a repair after a broken promise. The final choice groups the service into eight endings. The three chapters share a track, platform controls and the drawing code, with separate progress.

## Building the route

[Line](../Game/line.gd) represents the track as a continuous curve whose longitudinal coordinate ranges from 0 to 1,756. It returns the centre position, local slope and a right-handed coordinate frame. A metre of travel along a sloping, bending track advances the longitudinal coordinate by less than a metre. [Trip](../Game/trip.gd) accounts for that difference before moving the tram.

[Mountain](../Game/mountain.gd) manages sections of terrain around the player. The railway, sleepers, station props and four viaducts follow the same frame as the rolling stock. [Valley](../Game/valley.gd) carries the tram along that curve and offsets two groups of sliding doors in local space. In the follow view, blending two points on the bend avoids swinging the whole scene around a single tangent. The cab looks forward along the track, the roof view shows the next bend and the front view frames the tram itself.

![First light over the observatory after the last choice](observatory.webp)

The sky changes with distance. Four [beacon](../Game/beacon.gd) responses connect the last conversation to the closing scene. Low detail uses shorter draw and fog distances, disables the sun shadow and asks the viewport to reduce its 3D rendering scale. The interface stays at the window’s own layout size. Reduced motion also removes the camera bob and the time-varying sky movement.

## One clock for both builds

The browser and Windows both run 60 fixed simulation steps a second. Power, brake input, gradient and rolling resistance determine the change in speed. The requested force approaches its target gradually. Travel in one step uses the mean of the old and new speeds. Assisted driving applies a limit before a bridge and a second one on approach to the station. The player supplies power and can always brake.

On the climb the bell has a 0.41 second recovery time. Each delivery uses one bit, so a second ring can never double the score for a box. A distant chime and a visual prompt give the player two ways of recognising the moment to ring.

The report awards twice the remaining comfort percentage, 120 points per letter, 1.6 times the accuracy percentage rounded to the nearest point, 100 for a correct stop and 220 for a promise. Each leg can earn 920 points. The built-in test route earns 912, 917, 918 and 915, or **3,662** in total. Stamps affect the ending separately.

## Checkpoints

The [storage adapter](../Game/storage.gd) writes a small `user://snowline47.json` file. Godot maps it to the application data directory on Windows and to browser storage on the web. It records choices, stamped stations, completed legs, the ending and player preferences. The climb resumes from a station. From version 1.2.0 the return and freight shift have [independent station saves](red-switch.md#what-survives-a-restart). Each return carries its original summit checkpoint. A prior choice stays in place, so a reload can replay that stretch of track.

The loader checks the choice count, stamp mask, result ranges and boolean types. It reconstructs the score from each result before replacing the running state. The aim is to survive a damaged local checkpoint. Offline records are editable by the owner and are never submitted as verified public results.

## Access and presentation

[Paint](../Game/paint.gd) provides the drawing primitives. The [ticket and cab](ticket.md) use the five station seals, a four-hole punch and a single dashboard. In the chase and roof views the camera reserves space for the instruments on small displays. Each control registers a rectangle and an ID. Mouse, touch and keyboard use this directory of controls. On narrow screens the two replies stack, while the person and stamp shortcuts stay within reach of the player’s thumb.

The optional [reading panel](reading.webp) mirrors dialogue and decisions into HTML through [Reader](../Game/reader.gd). It can invoke controls present on the current screen. It has no operation to import data, set scores or skip ahead. During a ride the panel also offers a latched brake. F2 can move focus from the canvas into the panel without pausing. Leaving the game pauses the journey. Ring, brake and delivery prompts use a live region. A physical screen-reader pass is still outstanding.

The [film](../Game/tests/film.gd) is a scripted playthrough recorded with Godot Movie Maker on Windows. The driver uses ordinary keyboard actions. Unshown stretches run through the same simulation between shots. The camera, weather, passengers and music are rendered by the game. The site can reuse earlier clean footage because the instrument-free camera and the route are unchanged. The [dawn film](../Game/tests/dawn.gd) captures the optional service back to Dolinky in 24 seconds.
