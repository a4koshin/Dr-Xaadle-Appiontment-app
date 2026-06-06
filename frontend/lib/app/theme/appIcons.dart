import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Semantic Iconsax icons used across the app.
/// Linear icons by default; `*Bold` / `*_copy` variants for active states.
abstract final class AppIcons {
  AppIcons._();

  // Arrows & navigation
  static const back = Iconsax.arrow_left_2;
  static const forward = Iconsax.arrow_right_3;
  static const chevronRight = Iconsax.arrow_right_3;
  static const chevronDown = Iconsax.arrow_down_1;

  // Bottom nav
  static const home = Iconsax.home;
  static const homeBold = Iconsax.home_copy;
  static const calendar = Iconsax.calendar;
  static const calendarBold = Iconsax.calendar_copy;
  static const notification = Iconsax.notification;
  static const notificationBold = Iconsax.notification_copy;
  static const notificationOff = Iconsax.notification_status;
  static const profile = Iconsax.profile_circle;
  static const profileBold = Iconsax.profile_circle_copy;
  static const people = Iconsax.people;
  static const peopleBold = Iconsax.people_copy;

  // Video & calls
  static const video = Iconsax.video;
  static const videoBold = Iconsax.video_copy;
  static const videoOff = Iconsax.video_remove;
  static const videoCall = Iconsax.video_circle;

  // Auth
  static const eye = Iconsax.eye;
  static const eyeOff = Iconsax.eye_slash;

  // Actions
  static const add = Iconsax.add;
  static const edit = Iconsax.edit_2;
  static const editNote = Iconsax.note_text;
  static const close = Iconsax.close_circle;
  static const delete = Iconsax.trash;
  static const send = Iconsax.send_2;
  static const logout = Iconsax.logout;
  static const share = Iconsax.share;
  static const download = Iconsax.document_download;
  static const refresh = Iconsax.refresh;

  // Status
  static const info = Iconsax.info_circle;
  static const error = Iconsax.danger;
  static const warning = Iconsax.warning_2;
  static const success = Iconsax.tick_circle;
  static const successOutline = Iconsax.clipboard_tick;
  static const cancel = Iconsax.close_circle;
  static const cancelOutline = Iconsax.close_square;
  static const verified = Iconsax.verify;
  static const check = Iconsax.tick_circle;

  // Medical
  static const medical = Iconsax.hospital;
  static const medicalInfo = Iconsax.health;
  static const medication = Iconsax.health;
  static const health = Iconsax.health;
  static const heart = Iconsax.heart;
  static const monitorHeart = Iconsax.health;

  // Communication
  static const call = Iconsax.call;
  static const callEnd = Iconsax.call_slash;
  static const phone = Iconsax.mobile;
  static const phoneOutline = Iconsax.call;
  static const sms = Iconsax.sms;
  static const email = Iconsax.direct;
  static const message = Iconsax.message;
  static const support = Iconsax.message_question;

  // Media
  static const mic = Iconsax.microphone;
  static const micOff = Iconsax.microphone_slash;
  static const camera = Iconsax.camera;
  static const gallery = Iconsax.gallery;

  // People & ratings
  static const person = Iconsax.user;
  static const personBold = Iconsax.user_copy;
  static const star = Iconsax.star_1;
  static const starBold = Iconsax.star_1_copy;
  static const starOutline = Iconsax.star_slash;
  static const starEmpty = Iconsax.star;

  // Finance & work
  static const money = Iconsax.money;
  static const wallet = Iconsax.wallet;
  static const payment = Iconsax.wallet;
  static const work = Iconsax.briefcase;
  static const flag = Iconsax.flag;
  static const lock = Iconsax.lock;
  static const help = Iconsax.message_question;

  // Time & documents
  static const history = Iconsax.clock;
  static const clock = Iconsax.clock;
  static const timer = Iconsax.timer;
  static const schedule = Iconsax.calendar_1;
  static const receipt = Iconsax.receipt_2;
  static const document = Iconsax.document_text;
  static const note = Iconsax.note_text;
  static const task = Iconsax.clipboard_tick;
  static const pending = Iconsax.clipboard;
  static const hourglass = Iconsax.timer;
  static const eventAvailable = Iconsax.calendar_tick;
  static const eventBusy = Iconsax.calendar_remove;
  static const wifiOff = Iconsax.wifi_square;

  // Prescription fields
  static const dosage = Iconsax.colorfilter;
  static const frequency = Iconsax.repeat;
  static const duration = Iconsax.timer;

  // Health profile
  static const cake = Iconsax.cake;
  static const blood = Iconsax.drop;
  static const removeCircle = Iconsax.close_circle;
}
