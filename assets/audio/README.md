# Audio Assets

Place ambient sound files here. Godot supports OGG Vorbis (.ogg) and WAV (.wav).

## Expected files

| Filename | Category | Notes |
|---|---|---|
| rain.ogg | Rain | Looping rain ambience |
| street_crowd.ogg | Street Crowd | Looping crowd noise |
| forest.ogg | Forest | Looping forest/nature sounds |
| combat.ogg | Combat | Looping battle ambience |
| music.ogg | Music | Looping background music |

Free ambient audio sources:
- freesound.org (CC licensed)
- opengameart.org (various licenses)
- soundsnap.com (check licensing)

After adding files, update the `audio_path` in AudioTrackData.make_defaults()
inside `scripts/data/audio_track_data.gd`.
