---
name: dart-typed-models
description: >-
  Keeps Dart and Flutter code typed with model classes instead of loose values.
  Allows a record only for a natural pair such as (lat, lng) or (x, y), makes
  every function that takes more than one value take a single model instead,
  allows raw JSON maps only in a model's fromJson and toJson, bans dynamic
  everywhere else, and turns typedefs of records into models. Has two modes:
  rules to follow while writing Dart, and an audit that finds violations in a
  file, folder, or repository, proposes a model for each, and refactors after
  review. Use it whenever writing or reviewing Dart code that returns several
  values, takes several arguments, passes JSON maps around, or uses records,
  typedefs, destructuring, or dynamic, and whenever asked to clean up records,
  parameter lists, raw types, or "primitive obsession" in Dart, even if the
  word "model" is not used.
license: MIT
compatibility: Dart or Flutter project. The audit needs rg.
---

# Dart typed models

A record, a long parameter list, and a `Map<String, dynamic>` all carry data without a name. The reader has to work out what `(String, int, bool)` or the fourth `String` means, the analyzer can't stop two values from being swapped, and the same shape gets rebuilt in every caller. A model class names the data once, and every function that uses it gets shorter.

The skill has two modes:

- **Writing**: follow the rules below in every line of Dart you write or change. No report, no extra step.
- **Audit**: when asked to audit or clean up a file, folder, or repository, run the steps under "Audit". The scope is the path the user gave, and the whole repository otherwise.

## The rules

### 1. Records only for natural pairs

A record is fine when it holds exactly two values whose meaning is clear from their position, and the pair means the same thing everywhere: `(lat, lng)`, `(x, y)`, `(min, max)`, `(width, height)`, `(start, end)`. Named fields are fine for these too: `({double lat, double lng})`.

Everything else becomes a named class. That includes every record with three or more fields, pairs of unrelated values like `(User, bool)` or `(List<Item>, int)`, and every record behind a typedef (see rule 6).

Before you use even a natural pair, check whether a type for it already exists and use that instead: `Offset`, `Size`, `Rect`, `DateTimeRange`, `RangeValues`, `LatLng`, or a model in the project.

```dart
// Bad: the caller has to guess what the bool means.
Future<(User, bool)> signIn(Credentials credentials);

// Good
Future<SignInResult> signIn(Credentials credentials);

class const SignInResult({
  required final User user,
  required final bool isNewUser,
}) extends Equatable {
  @override
  List<Object?> get props => [user, isNewUser];
}
```

When a function returns either a value or a failure, use a sealed class instead of `(T?, Error?)`:

```dart
sealed class SignInResult;

final class SignInSuccess(final User user) extends SignInResult;

final class SignInFailure(final String reason) extends SignInResult;
```

### 2. Patterns: destructure models, not anonymous records

Pattern matching stays: `switch` over a sealed class, object patterns like `case User(:final name)`, and guard clauses with `case`. What goes is destructuring an anonymous record to move values around, like `final (user, isNew, token) = await signIn();`. Destructuring a natural pair is fine: `final (lat, lng) = position;`.

### 3. One parameter, or one model

A function takes at most one parameter. When it needs two or more values, it takes a single model that holds them. Count every parameter: positional, optional, and named, flags included.

The rule is a fixed count on purpose. Whether two values "belong together" is a judgment call that gives different answers each time; a count doesn't. It also keeps signatures stable: adding a value adds a field, not a parameter every caller has to pass.

```dart
// Bad
Future<void> createUser(String firstName, String lastName, String email);
Future<List<Order>> fetchOrders(String userId, {bool force = false});

// Good
Future<User> findUser(String id);
Future<void> createUser(NewUser user);
Future<List<Order>> fetchOrders(OrderQuery query);

class const OrderQuery({required final String userId, final bool force = false})
    extends Equatable {
  @override
  List<Object?> get props => [userId, force];
}
```

A single value stays raw: `findUser(String id)` doesn't become `findUser(FindUserParams params)`. The rule applies to public and private functions, methods, and function types alike: `void Function(String, int)` becomes `void Function(Purchase)`.

Naming is what makes this work. Name the model after what it is (`OrderQuery`, `Credentials`, `NewUser`), and reuse a model that already holds the values. A codebase full of `XParams` classes means the names need another look.

These are exempt:

- Flutter widget constructors. Named widget parameters are already readable.
- A model's own constructor, `copyWith`, and `fromJson`, since they exist to build the model.
- Overrides of an API you don't own, such as `build(BuildContext context)` or a package interface.
- Constructors that take a class's dependencies, such as a bloc taking its repositories or a repository taking its clients. They wire objects together and don't carry data.
- Callbacks whose shape a framework or package sets, such as `itemBuilder: (context, index)` or a `sort` comparator.
- Generated code (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`).

### 4. `Map<String, dynamic>` only in `fromJson` and `toJson`

JSON turns into a model at the boundary where it arrives. The map type appears in a model's `fromJson` parameter and `toJson` return type, and as a cast handed straight into `fromJson`:

```dart
final user = User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
```

It never appears as a variable, field, parameter, or return type anywhere else. A repository, bloc, or helper that passes a map around takes or returns the model instead. The same applies to `Map<String, Object?>` used as a stand-in for a model.

### 5. No `dynamic`

Don't write `dynamic` anywhere else: not as a type, a type argument, a `var` that infers it, or a `List<dynamic>`. Use the real type, a model, a sealed class, or a generic `T`. When a value is unknown, like a caught error, use `Object` and narrow it with `is` or a `switch`.

### 6. Typedefs don't get around the rules

A typedef gives a shape a name without making it a type, so it hides the problem instead of fixing it. Every typedef of a record becomes a model, natural pairs included: once a pair deserves a name, it deserves a class. A typedef of `Map<String, dynamic>` or anything holding `dynamic` goes too; use the model instead.

```dart
// Bad
typedef StoreDistance = (Store store, double km);
typedef Coordinates = (double, double);
typedef Json = Map<String, dynamic>;

// Good
class const StoreDistance({
  required final Store store,
  required final double km,
}) extends Equatable { ... }

class const Coordinates({
  required final double lat,
  required final double lng,
}) extends Equatable { ... }
```

Typedefs are fine for collections of models and for function types:

```dart
typedef Stores = List<Store>;
typedef StoreFilter = bool Function(Store store);
typedef ValueBuilder<T> = T Function();
```

The aliased type still follows the other rules: a function type takes at most one parameter, and a collection holds models, not records.

## The model's shape

Follow the model style the project already uses. Without one, write:

- a primary constructor that declares the fields, `const` when it can be, with named, `required final` parameters
- `Equatable` with every field in `props`
- `copyWith` only when callers need it
- `fromJson`/`toJson` only when the model crosses a JSON boundary, written with `json_serializable` when the project uses it

```dart
class const Address({
  required final String street,
  required final String city,
  required final String zip,
}) extends Equatable {
  factory fromJson(Map<String, dynamic> json) => Address(
    street: json['street'] as String,
    city: json['city'] as String,
    zip: json['zip'] as String,
  );

  Map<String, dynamic> toJson() => {'street': street, 'city': city, 'zip': zip};

  @override
  List<Object?> get props => [street, city, zip];
}
```

A check that needs a method call, like `end.isBefore(start)`, can't run in a `const` constructor. Drop `const` and put the check in the constructor's in-body part, or in a factory when it must run in release builds:

```dart
class Period({required final DateTime start, required final DateTime end})
    extends Equatable {
  this : assert(!end.isBefore(start), 'end must not be before start');

  @override
  List<Object?> get props => [start, end];
}
```

Primary constructors need Dart 3.13 or later. On an older SDK constraint, write the same class with `final` fields and an in-body constructor, and don't raise the constraint just for this.

Name the model after what it is in the domain (`Address`, `SignInResult`, `OrderQuery`), not after the function (`CreateUserParams`), unless nothing better exists. Put it next to the other models of its package, and export it if the function using it is public. Check whether a model with the same fields already exists before adding one.

## Audit

### 1. Learn the project

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, and the README. Note the model style (`Equatable`, `json_serializable`, `freezed`, `dart_mappable`), where models live, and the commands for formatting, analysis, and tests. Use `fvm dart` and `fvm flutter` when the project has a `.fvmrc`. Run the analyzer once and save its warnings, so warnings that were already there aren't blamed on the refactor.

### 2. Find the violations

Search the scope with `rg`, which skips ignored files. Exclude generated files with `-g '!*.g.dart' -g '!*.freezed.dart' -g '!*.mocks.dart'`.

```sh
# Record types in signatures, fields, type arguments, and typedefs
rg -n --type dart -P '\(\{?[^()]*,[^()]*\}?\)\??(\s*>|\s+(get\s+)?\w+\s*(=>|[(;=,)}]))|=\s*\(\{?\s*[A-Z]\w*[^()]*,[^()]*\)\s*;' [path]

# Destructuring
rg -n --type dart -P '(final|var)\s*\(|case\s*\(' [path]

# Declarations with 2 or more parameters
rg -n --type dart -U -P '\w+\s*\(\s*[{\[]?\s*(?:(?:required\s+)?[\w.]+(?:<[^()]*?>)?\??\s+\w+(?:\s*=\s*[^,()]+)?\s*,\s*[{\[]?\s*){1,}' [path]

# dynamic and JSON maps
rg -n --type dart -w dynamic [path]

# Every typedef
rg -n --type dart -U -P '^[ \t]*typedef\b[^;]*;' [path]
```

The patterns can match too much or too little, so read every hit with the code around it. The parameter search can miss function types and match a single parameter with a trailing comma. Drop the hits the rules allow: natural pairs written without a typedef, typedefs of collections and function types that follow the rules, exempt constructors and overrides, `fromJson`/`toJson`, and the cast into `fromJson`. When a typedef becomes a model, every place that uses the typedef name changes too.

### 3. Group and propose

Group the violations by the model that fixes them. One model often fixes several: the same `(User, bool)` returned by three functions, or `street, city, zip` passed through five layers. Functions that take the same values share one model. For each group, propose:

- the model's name, fields, and file
- every function, call site, and test that changes
- a model that already exists and fits, when there is one

Then stop before changing anything. Give the report in your reply: the count per rule, each group with its proposal, and the hits you dropped with the reason. When the scope holds several packages, propose one commit or pull request per package. End with a question, using the agent's question tool when it has one: which groups to apply, any name or field to change, and whether to open a pull request. Something the user didn't answer counts as a no.

### 4. Refactor

Apply only the approved groups, one group at a time:

1. Add the model, with tests for its equality, and for `fromJson`/`toJson` when it has them.
2. Change the function signatures to take or return the model.
3. Update every caller and every test, including mocks and `when(...)` stubs.
4. Run the analyzer: it lists the call sites still left.

A refactor must not change behavior. Keep public API changes in the report, since they break the package's users; a published package needs a breaking-change note in its changelog.

### 5. Verify

Run the formatter on the changed files, the analyzer, and the tests of every changed package with coverage. Compare the analyzer's warnings with the ones saved in step 1, keep coverage where it was (100% on VGV packages), and rerun the searches of step 2: only allowed hits should remain.

### 6. Report

List the models added, the functions changed, the public API changes, and the hits left in scope with the reason each stayed. Commit each group as `refactor: replace <shape> with <Model>`, or one commit per package when the user approved splitting. Open a pull request only if the user said yes to it in step 3.
