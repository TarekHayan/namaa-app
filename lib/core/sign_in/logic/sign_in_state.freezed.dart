// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sign_in_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SignInState {

 SignInScreen get screen; CodeFlow get flow;/// Signing in was opened from creating an account, so Back returns there.
 bool get fromCreate;/// The screen that the browser was opened from.
 SignInScreen get browserFrom;/// The plant sleeps: somebody signed out here, and has hardly written yet.
 bool get asleep;/// The server signed this device out, and signing in says so.
 bool get safety;/// As it was written. It goes with the person from screen to screen.
 String get email;/// How many characters the password has.
 int get letters;/// What a new password has of what it needs.
 Set<PasswordRule> get metRules; bool get busy; EmailProblem? get emailProblem; PasswordProblem? get passwordProblem; SignInNews? get news;/// Grows each time something is refused, so the page answers each one.
 int get refusals;/// The field that gets the focus with the last refusal.
 SignInField? get focus;/// The code itself is never here either.
 CodeMessage get message;/// Another code is being asked for.
 bool get resending;/// Grows with each code that was sent again, so the boxes empty.
 int get resends;/// The server took the code, or let the person in.
 bool get accepted;/// Google's window is over the form, or has just let the person in. The
/// form does nothing.
 bool get withGoogle;/// The person has chosen an account in Google's window, and the server is
/// asked.
 bool get googleChosen;/// The person is in. It turns once, and the page opens the app.
 bool get entered;/// How the wait for the data of the account began.
 ReadyWay get way;/// The data of the account is here, so the wait may end.
 bool get arrived;/// Grows each time the account has left, so the page empties its fields.
 int get departures;
/// Create a copy of SignInState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SignInStateCopyWith<SignInState> get copyWith => _$SignInStateCopyWithImpl<SignInState>(this as SignInState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SignInState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SignInState&&(identical(other.screen, _this.screen) || other.screen == _this.screen)&&(identical(other.flow, _this.flow) || other.flow == _this.flow)&&(identical(other.fromCreate, _this.fromCreate) || other.fromCreate == _this.fromCreate)&&(identical(other.browserFrom, _this.browserFrom) || other.browserFrom == _this.browserFrom)&&(identical(other.asleep, _this.asleep) || other.asleep == _this.asleep)&&(identical(other.safety, _this.safety) || other.safety == _this.safety)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.letters, _this.letters) || other.letters == _this.letters)&&const DeepCollectionEquality().equals(other.metRules, _this.metRules)&&(identical(other.busy, _this.busy) || other.busy == _this.busy)&&(identical(other.emailProblem, _this.emailProblem) || other.emailProblem == _this.emailProblem)&&(identical(other.passwordProblem, _this.passwordProblem) || other.passwordProblem == _this.passwordProblem)&&(identical(other.news, _this.news) || other.news == _this.news)&&(identical(other.refusals, _this.refusals) || other.refusals == _this.refusals)&&(identical(other.focus, _this.focus) || other.focus == _this.focus)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.resending, _this.resending) || other.resending == _this.resending)&&(identical(other.resends, _this.resends) || other.resends == _this.resends)&&(identical(other.accepted, _this.accepted) || other.accepted == _this.accepted)&&(identical(other.withGoogle, _this.withGoogle) || other.withGoogle == _this.withGoogle)&&(identical(other.googleChosen, _this.googleChosen) || other.googleChosen == _this.googleChosen)&&(identical(other.entered, _this.entered) || other.entered == _this.entered)&&(identical(other.way, _this.way) || other.way == _this.way)&&(identical(other.arrived, _this.arrived) || other.arrived == _this.arrived)&&(identical(other.departures, _this.departures) || other.departures == _this.departures));
}


@override
int get hashCode {
  final _this = this as SignInState;
  return Object.hashAll([runtimeType,_this.screen,_this.flow,_this.fromCreate,_this.browserFrom,_this.asleep,_this.safety,_this.email,_this.letters,const DeepCollectionEquality().hash(_this.metRules),_this.busy,_this.emailProblem,_this.passwordProblem,_this.news,_this.refusals,_this.focus,_this.message,_this.resending,_this.resends,_this.accepted,_this.withGoogle,_this.googleChosen,_this.entered,_this.way,_this.arrived,_this.departures]);
}

@override
String toString() {
  final _this = this as SignInState;
  return 'SignInState(screen: ${_this.screen}, flow: ${_this.flow}, fromCreate: ${_this.fromCreate}, browserFrom: ${_this.browserFrom}, asleep: ${_this.asleep}, safety: ${_this.safety}, email: ${_this.email}, letters: ${_this.letters}, metRules: ${_this.metRules}, busy: ${_this.busy}, emailProblem: ${_this.emailProblem}, passwordProblem: ${_this.passwordProblem}, news: ${_this.news}, refusals: ${_this.refusals}, focus: ${_this.focus}, message: ${_this.message}, resending: ${_this.resending}, resends: ${_this.resends}, accepted: ${_this.accepted}, withGoogle: ${_this.withGoogle}, googleChosen: ${_this.googleChosen}, entered: ${_this.entered}, way: ${_this.way}, arrived: ${_this.arrived}, departures: ${_this.departures})';
}


}

/// @nodoc
abstract mixin class $SignInStateCopyWith<$Res>  {
  factory $SignInStateCopyWith(SignInState value, $Res Function(SignInState) _then) = _$SignInStateCopyWithImpl;
@useResult
$Res call({
 SignInScreen screen, CodeFlow flow, bool fromCreate, SignInScreen browserFrom, bool asleep, bool safety, String email, int letters, Set<PasswordRule> metRules, bool busy, EmailProblem? emailProblem, PasswordProblem? passwordProblem, SignInNews? news, int refusals, SignInField? focus, CodeMessage message, bool resending, int resends, bool accepted, bool withGoogle, bool googleChosen, bool entered, ReadyWay way, bool arrived, int departures
});




}
/// @nodoc
class _$SignInStateCopyWithImpl<$Res>
    implements $SignInStateCopyWith<$Res> {
  _$SignInStateCopyWithImpl(this._self, this._then);

  final SignInState _self;
  final $Res Function(SignInState) _then;

/// Create a copy of SignInState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? screen = null,Object? flow = null,Object? fromCreate = null,Object? browserFrom = null,Object? asleep = null,Object? safety = null,Object? email = null,Object? letters = null,Object? metRules = null,Object? busy = null,Object? emailProblem = freezed,Object? passwordProblem = freezed,Object? news = freezed,Object? refusals = null,Object? focus = freezed,Object? message = null,Object? resending = null,Object? resends = null,Object? accepted = null,Object? withGoogle = null,Object? googleChosen = null,Object? entered = null,Object? way = null,Object? arrived = null,Object? departures = null,}) {
  return _then(SignInState(
screen: null == screen ? _self.screen : screen // ignore: cast_nullable_to_non_nullable
as SignInScreen,flow: null == flow ? _self.flow : flow // ignore: cast_nullable_to_non_nullable
as CodeFlow,fromCreate: null == fromCreate ? _self.fromCreate : fromCreate // ignore: cast_nullable_to_non_nullable
as bool,browserFrom: null == browserFrom ? _self.browserFrom : browserFrom // ignore: cast_nullable_to_non_nullable
as SignInScreen,asleep: null == asleep ? _self.asleep : asleep // ignore: cast_nullable_to_non_nullable
as bool,safety: null == safety ? _self.safety : safety // ignore: cast_nullable_to_non_nullable
as bool,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,letters: null == letters ? _self.letters : letters // ignore: cast_nullable_to_non_nullable
as int,metRules: null == metRules ? _self.metRules : metRules // ignore: cast_nullable_to_non_nullable
as Set<PasswordRule>,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,emailProblem: freezed == emailProblem ? _self.emailProblem : emailProblem // ignore: cast_nullable_to_non_nullable
as EmailProblem?,passwordProblem: freezed == passwordProblem ? _self.passwordProblem : passwordProblem // ignore: cast_nullable_to_non_nullable
as PasswordProblem?,news: freezed == news ? _self.news : news // ignore: cast_nullable_to_non_nullable
as SignInNews?,refusals: null == refusals ? _self.refusals : refusals // ignore: cast_nullable_to_non_nullable
as int,focus: freezed == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as SignInField?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as CodeMessage,resending: null == resending ? _self.resending : resending // ignore: cast_nullable_to_non_nullable
as bool,resends: null == resends ? _self.resends : resends // ignore: cast_nullable_to_non_nullable
as int,accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as bool,withGoogle: null == withGoogle ? _self.withGoogle : withGoogle // ignore: cast_nullable_to_non_nullable
as bool,googleChosen: null == googleChosen ? _self.googleChosen : googleChosen // ignore: cast_nullable_to_non_nullable
as bool,entered: null == entered ? _self.entered : entered // ignore: cast_nullable_to_non_nullable
as bool,way: null == way ? _self.way : way // ignore: cast_nullable_to_non_nullable
as ReadyWay,arrived: null == arrived ? _self.arrived : arrived // ignore: cast_nullable_to_non_nullable
as bool,departures: null == departures ? _self.departures : departures // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SignInState].
extension SignInStatePatterns on SignInState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SignInState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SignInState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SignInState value)  $default,){
final _that = this;
switch (_that) {
case _SignInState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SignInState value)?  $default,){
final _that = this;
switch (_that) {
case _SignInState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SignInScreen screen,  CodeFlow flow,  bool fromCreate,  SignInScreen browserFrom,  bool asleep,  bool safety,  String email,  int letters,  Set<PasswordRule> metRules,  bool busy,  EmailProblem? emailProblem,  PasswordProblem? passwordProblem,  SignInNews? news,  int refusals,  SignInField? focus,  CodeMessage message,  bool resending,  int resends,  bool accepted,  bool withGoogle,  bool googleChosen,  bool entered,  ReadyWay way,  bool arrived,  int departures)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SignInState() when $default != null:
return $default(_that.screen,_that.flow,_that.fromCreate,_that.browserFrom,_that.asleep,_that.safety,_that.email,_that.letters,_that.metRules,_that.busy,_that.emailProblem,_that.passwordProblem,_that.news,_that.refusals,_that.focus,_that.message,_that.resending,_that.resends,_that.accepted,_that.withGoogle,_that.googleChosen,_that.entered,_that.way,_that.arrived,_that.departures);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SignInScreen screen,  CodeFlow flow,  bool fromCreate,  SignInScreen browserFrom,  bool asleep,  bool safety,  String email,  int letters,  Set<PasswordRule> metRules,  bool busy,  EmailProblem? emailProblem,  PasswordProblem? passwordProblem,  SignInNews? news,  int refusals,  SignInField? focus,  CodeMessage message,  bool resending,  int resends,  bool accepted,  bool withGoogle,  bool googleChosen,  bool entered,  ReadyWay way,  bool arrived,  int departures)  $default,) {final _that = this;
switch (_that) {
case _SignInState():
return $default(_that.screen,_that.flow,_that.fromCreate,_that.browserFrom,_that.asleep,_that.safety,_that.email,_that.letters,_that.metRules,_that.busy,_that.emailProblem,_that.passwordProblem,_that.news,_that.refusals,_that.focus,_that.message,_that.resending,_that.resends,_that.accepted,_that.withGoogle,_that.googleChosen,_that.entered,_that.way,_that.arrived,_that.departures);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SignInScreen screen,  CodeFlow flow,  bool fromCreate,  SignInScreen browserFrom,  bool asleep,  bool safety,  String email,  int letters,  Set<PasswordRule> metRules,  bool busy,  EmailProblem? emailProblem,  PasswordProblem? passwordProblem,  SignInNews? news,  int refusals,  SignInField? focus,  CodeMessage message,  bool resending,  int resends,  bool accepted,  bool withGoogle,  bool googleChosen,  bool entered,  ReadyWay way,  bool arrived,  int departures)?  $default,) {final _that = this;
switch (_that) {
case _SignInState() when $default != null:
return $default(_that.screen,_that.flow,_that.fromCreate,_that.browserFrom,_that.asleep,_that.safety,_that.email,_that.letters,_that.metRules,_that.busy,_that.emailProblem,_that.passwordProblem,_that.news,_that.refusals,_that.focus,_that.message,_that.resending,_that.resends,_that.accepted,_that.withGoogle,_that.googleChosen,_that.entered,_that.way,_that.arrived,_that.departures);case _:
  return null;

}
}

}

/// @nodoc


class _SignInState extends SignInState {
  const _SignInState({this.screen = SignInScreen.create, this.flow = CodeFlow.create, this.fromCreate = false, this.browserFrom = SignInScreen.create, this.asleep = false, this.safety = false, this.email = '', this.letters = 0,  Set<PasswordRule> metRules = const <PasswordRule>{}, this.busy = false, this.emailProblem, this.passwordProblem, this.news, this.refusals = 0, this.focus, this.message = CodeMessage.none, this.resending = false, this.resends = 0, this.accepted = false, this.withGoogle = false, this.googleChosen = false, this.entered = false, this.way = ReadyWay.start, this.arrived = false, this.departures = 0}): _metRules = metRules,super._();
  

@override@JsonKey() final  SignInScreen screen;
@override@JsonKey() final  CodeFlow flow;
/// Signing in was opened from creating an account, so Back returns there.
@override@JsonKey() final  bool fromCreate;
/// The screen that the browser was opened from.
@override@JsonKey() final  SignInScreen browserFrom;
/// The plant sleeps: somebody signed out here, and has hardly written yet.
@override@JsonKey() final  bool asleep;
/// The server signed this device out, and signing in says so.
@override@JsonKey() final  bool safety;
/// As it was written. It goes with the person from screen to screen.
@override@JsonKey() final  String email;
/// How many characters the password has.
@override@JsonKey() final  int letters;
/// What a new password has of what it needs.
 final  Set<PasswordRule> _metRules;
/// What a new password has of what it needs.
@override@JsonKey() Set<PasswordRule> get metRules {
  if (_metRules is EqualUnmodifiableSetView) return _metRules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_metRules);
}

@override@JsonKey() final  bool busy;
@override final  EmailProblem? emailProblem;
@override final  PasswordProblem? passwordProblem;
@override final  SignInNews? news;
/// Grows each time something is refused, so the page answers each one.
@override@JsonKey() final  int refusals;
/// The field that gets the focus with the last refusal.
@override final  SignInField? focus;
/// The code itself is never here either.
@override@JsonKey() final  CodeMessage message;
/// Another code is being asked for.
@override@JsonKey() final  bool resending;
/// Grows with each code that was sent again, so the boxes empty.
@override@JsonKey() final  int resends;
/// The server took the code, or let the person in.
@override@JsonKey() final  bool accepted;
/// Google's window is over the form, or has just let the person in. The
/// form does nothing.
@override@JsonKey() final  bool withGoogle;
/// The person has chosen an account in Google's window, and the server is
/// asked.
@override@JsonKey() final  bool googleChosen;
/// The person is in. It turns once, and the page opens the app.
@override@JsonKey() final  bool entered;
/// How the wait for the data of the account began.
@override@JsonKey() final  ReadyWay way;
/// The data of the account is here, so the wait may end.
@override@JsonKey() final  bool arrived;
/// Grows each time the account has left, so the page empties its fields.
@override@JsonKey() final  int departures;

/// Create a copy of SignInState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SignInStateCopyWith<_SignInState> get copyWith => __$SignInStateCopyWithImpl<_SignInState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SignInState&&(identical(other.screen, screen) || other.screen == screen)&&(identical(other.flow, flow) || other.flow == flow)&&(identical(other.fromCreate, fromCreate) || other.fromCreate == fromCreate)&&(identical(other.browserFrom, browserFrom) || other.browserFrom == browserFrom)&&(identical(other.asleep, asleep) || other.asleep == asleep)&&(identical(other.safety, safety) || other.safety == safety)&&(identical(other.email, email) || other.email == email)&&(identical(other.letters, letters) || other.letters == letters)&&const DeepCollectionEquality().equals(other.metRules, _metRules)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.emailProblem, emailProblem) || other.emailProblem == emailProblem)&&(identical(other.passwordProblem, passwordProblem) || other.passwordProblem == passwordProblem)&&(identical(other.news, news) || other.news == news)&&(identical(other.refusals, refusals) || other.refusals == refusals)&&(identical(other.focus, focus) || other.focus == focus)&&(identical(other.message, message) || other.message == message)&&(identical(other.resending, resending) || other.resending == resending)&&(identical(other.resends, resends) || other.resends == resends)&&(identical(other.accepted, accepted) || other.accepted == accepted)&&(identical(other.withGoogle, withGoogle) || other.withGoogle == withGoogle)&&(identical(other.googleChosen, googleChosen) || other.googleChosen == googleChosen)&&(identical(other.entered, entered) || other.entered == entered)&&(identical(other.way, way) || other.way == way)&&(identical(other.arrived, arrived) || other.arrived == arrived)&&(identical(other.departures, departures) || other.departures == departures));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,screen,flow,fromCreate,browserFrom,asleep,safety,email,letters,const DeepCollectionEquality().hash(_metRules),busy,emailProblem,passwordProblem,news,refusals,focus,message,resending,resends,accepted,withGoogle,googleChosen,entered,way,arrived,departures]);
}

@override
String toString() {
    return 'SignInState(screen: $screen, flow: $flow, fromCreate: $fromCreate, browserFrom: $browserFrom, asleep: $asleep, safety: $safety, email: $email, letters: $letters, metRules: $metRules, busy: $busy, emailProblem: $emailProblem, passwordProblem: $passwordProblem, news: $news, refusals: $refusals, focus: $focus, message: $message, resending: $resending, resends: $resends, accepted: $accepted, withGoogle: $withGoogle, googleChosen: $googleChosen, entered: $entered, way: $way, arrived: $arrived, departures: $departures)';
}


}

/// @nodoc
abstract mixin class _$SignInStateCopyWith<$Res> implements $SignInStateCopyWith<$Res> {
  factory _$SignInStateCopyWith(_SignInState value, $Res Function(_SignInState) _then) = __$SignInStateCopyWithImpl;
@override @useResult
$Res call({
 SignInScreen screen, CodeFlow flow, bool fromCreate, SignInScreen browserFrom, bool asleep, bool safety, String email, int letters, Set<PasswordRule> metRules, bool busy, EmailProblem? emailProblem, PasswordProblem? passwordProblem, SignInNews? news, int refusals, SignInField? focus, CodeMessage message, bool resending, int resends, bool accepted, bool withGoogle, bool googleChosen, bool entered, ReadyWay way, bool arrived, int departures
});




}
/// @nodoc
class __$SignInStateCopyWithImpl<$Res>
    implements _$SignInStateCopyWith<$Res> {
  __$SignInStateCopyWithImpl(this._self, this._then);

  final _SignInState _self;
  final $Res Function(_SignInState) _then;

/// Create a copy of SignInState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? screen = null,Object? flow = null,Object? fromCreate = null,Object? browserFrom = null,Object? asleep = null,Object? safety = null,Object? email = null,Object? letters = null,Object? metRules = null,Object? busy = null,Object? emailProblem = freezed,Object? passwordProblem = freezed,Object? news = freezed,Object? refusals = null,Object? focus = freezed,Object? message = null,Object? resending = null,Object? resends = null,Object? accepted = null,Object? withGoogle = null,Object? googleChosen = null,Object? entered = null,Object? way = null,Object? arrived = null,Object? departures = null,}) {
  return _then(_SignInState(
screen: null == screen ? _self.screen : screen // ignore: cast_nullable_to_non_nullable
as SignInScreen,flow: null == flow ? _self.flow : flow // ignore: cast_nullable_to_non_nullable
as CodeFlow,fromCreate: null == fromCreate ? _self.fromCreate : fromCreate // ignore: cast_nullable_to_non_nullable
as bool,browserFrom: null == browserFrom ? _self.browserFrom : browserFrom // ignore: cast_nullable_to_non_nullable
as SignInScreen,asleep: null == asleep ? _self.asleep : asleep // ignore: cast_nullable_to_non_nullable
as bool,safety: null == safety ? _self.safety : safety // ignore: cast_nullable_to_non_nullable
as bool,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,letters: null == letters ? _self.letters : letters // ignore: cast_nullable_to_non_nullable
as int,metRules: null == metRules ? _self._metRules : metRules // ignore: cast_nullable_to_non_nullable
as Set<PasswordRule>,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,emailProblem: freezed == emailProblem ? _self.emailProblem : emailProblem // ignore: cast_nullable_to_non_nullable
as EmailProblem?,passwordProblem: freezed == passwordProblem ? _self.passwordProblem : passwordProblem // ignore: cast_nullable_to_non_nullable
as PasswordProblem?,news: freezed == news ? _self.news : news // ignore: cast_nullable_to_non_nullable
as SignInNews?,refusals: null == refusals ? _self.refusals : refusals // ignore: cast_nullable_to_non_nullable
as int,focus: freezed == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as SignInField?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as CodeMessage,resending: null == resending ? _self.resending : resending // ignore: cast_nullable_to_non_nullable
as bool,resends: null == resends ? _self.resends : resends // ignore: cast_nullable_to_non_nullable
as int,accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as bool,withGoogle: null == withGoogle ? _self.withGoogle : withGoogle // ignore: cast_nullable_to_non_nullable
as bool,googleChosen: null == googleChosen ? _self.googleChosen : googleChosen // ignore: cast_nullable_to_non_nullable
as bool,entered: null == entered ? _self.entered : entered // ignore: cast_nullable_to_non_nullable
as bool,way: null == way ? _self.way : way // ignore: cast_nullable_to_non_nullable
as ReadyWay,arrived: null == arrived ? _self.arrived : arrived // ignore: cast_nullable_to_non_nullable
as bool,departures: null == departures ? _self.departures : departures // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
