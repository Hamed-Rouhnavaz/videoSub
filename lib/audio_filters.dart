/// FFmpeg audio filter that removes rumble and steady background noise.
const String kDenoiseFilter = 'highpass=f=80,afftdn=nr=14:nf=-30';
