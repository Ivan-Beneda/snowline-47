# Last train · music and effects

A short waltz accompanies the final tram of the day. A felt-like lead plays against a second line one octave up. Bell strikes move between the left and right channels. Short, cross-fed delays wrap around the end of the phrase to keep the loop continuous.

The [generator](score.py) builds the stereo score and eleven mono effects at 32 kHz. A seeded NumPy generator supplies the timing and noise components. The checked-in files are sufficient to play both editions. To regenerate them from the repository root, use Python 3 with NumPy and an FFmpeg build with libvorbis.

```sh
python art/sound/score.py --ffmpeg ffmpeg
```

The generator rejects non-finite samples, limits the peak of each sound and checks the written bytes. Different encoders may package a Vorbis stream differently. The waveform sources contain no imported recordings.

The [runtime mixer](../../Game/score.gd) varies the motor pitch with speed. Wheel joints are spaced by distance, footsteps by how far the person has walked. A bridge deepens each joint sound. Switching to the cab softens the wind. Pausing reduces the mix. Browsers wait for a player input to start audio, and music and sound have independent switches.

| Cue | Feedback |
| --- | --- |
| stamp | The ticket gains its station mark. |
| sign | The nearest undelivered post box enters bell range. |
| bell | A second pitch confirms a delivered letter. |
| whistle | The train starts or reaches the last 91 units before a stop. |
| brake and stars | Arrival and a fulfilled promise. |
