enum MusicTrack {
  village('sky.wav'),
  skyward('skyward.mp3'),
  moonwell('moonwell.mp3'),
  nightfall('nightfall.mp3'),
  ironmarch('ironmarch.mp3'),
  eclipse('eclipse.mp3');

  const MusicTrack(this.file);
  final String file;

  static MusicTrack forWave(int wave) =>
      values[(1 + (wave - 1) ~/ 10).clamp(1, values.length - 1).toInt()];

  MusicTrack? get next => index + 1 < values.length ? values[index + 1] : null;
}
