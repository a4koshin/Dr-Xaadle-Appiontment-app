enum AudioCallStatus {
  idle,
  calling,
  ringing,
  connecting,
  connected,
  reconnecting,
  declined,
  busy,
  missed,
  ended,
  failed,
}

String audioCallStatusLabel(AudioCallStatus status) {
  switch (status) {
    case AudioCallStatus.idle:
      return '';
    case AudioCallStatus.calling:
      return 'Calling...';
    case AudioCallStatus.ringing:
      return 'Incoming audio call';
    case AudioCallStatus.connecting:
      return 'Connecting...';
    case AudioCallStatus.connected:
      return 'Connected';
    case AudioCallStatus.reconnecting:
      return 'Reconnecting...';
    case AudioCallStatus.declined:
      return 'Call declined';
    case AudioCallStatus.busy:
      return 'Busy';
    case AudioCallStatus.missed:
      return 'Missed call';
    case AudioCallStatus.ended:
      return 'Call ended';
    case AudioCallStatus.failed:
      return 'Call failed';
  }
}

bool isAudioCallTerminal(AudioCallStatus status) {
  switch (status) {
    case AudioCallStatus.declined:
    case AudioCallStatus.busy:
    case AudioCallStatus.missed:
    case AudioCallStatus.ended:
    case AudioCallStatus.failed:
      return true;
    default:
      return false;
  }
}
