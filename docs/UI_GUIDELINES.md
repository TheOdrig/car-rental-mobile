# UI guidelines

How the app tells a reader that something failed, needs attention or succeeded, and the accessibility rules the tests enforce. The rule is one quiet pattern per situation. There is no snackbar or toast layer in this version.

Shared widgets live in `lib/src/shared/presentation/`. Copy stays in each feature's `*_copy.dart`.

## Patterns

Pick exactly one per situation.

| Situation | Pattern | Widget | Rule |
| --- | --- | --- | --- |
| One form field is wrong | Inline field error | `AppTextField(errorText:)` | One line under the field, sentence case, error colour. After the first submit it updates as the user types, with an animated height so nothing jumps |
| A form or action finished or failed and the result belongs to this screen | Result banner | `NoticeBanner` (`.success`, `.error`, `forNote`) | At the top of the scroll view, a live region. Success is one short sentence; an error may carry a title. The profile and security screens scroll to the top when a new result arrives, so it is never out of sight |
| Sign-in and sign-up failures | Auth banner | `NoticeBanner.error(layout: NoticeLayout.bar, onDismiss:)` | Above the first field, dismissible |
| A screen or tab has nothing to show, or could not load | State view | `StateMessage` | Icon, one title, at most one sentence, at most one action (`Try again` or the way forward) |
| A part of a loaded page failed | Inline retry | A text line plus a `Try again` action in the section | Never replaces the whole page |
| A destructive or irreversible step, or leaving unsaved work | Confirm dialog | `showConfirmDialog` | Title as a question, one sentence of consequence, a safe button on the left, the explicit verb on the right. Never "OK" or "Yes" |
| Cancelling a rental that carries a payment outcome | Cancel dialog layer | `CancelDialogLayer` | Carries the payment copy a plain confirm cannot |
| Loading | Skeleton | `SkeletonBox`, `SkeletonList`, `SkeletonFrame` | Same layout as the loaded page, no text |

### Where feedback goes

| Place | When |
| --- | --- |
| On the field | The error belongs to one field |
| Banner on the screen | The result belongs to the form or action the reader just took, or it is a lasting page condition |
| State view | The whole screen cannot show its content |
| Dialog | The reader must decide before anything happens |
| Silent | The UI already says it: an item appears or disappears, a counter changes |

A result that disappears on a timer is easy to miss while the reader looks at the Save button of a long form, which is why results stay on the screen until the reader acts. If a snackbar is added later it is for a result that is visible nowhere else, never for an error, and it must respect `MediaQuery.accessibleNavigation` (no timeout with a screen reader) and `disableAnimations`.

A failure is never shown with the success tone, and a banner is not a tooltip for a disabled control.

## Copy rules

- English only; there is no localization layer.
- An error says what failed and, when the reader can act, what to do next ("Check your connection and try again."). It never shows a status code, a stack trace or a raw exception.
- Text from the API is shown only where the API owns the message, such as a field validation message or a damage dispute rejection. Everything else maps to app copy.
- Titles and buttons follow the capitalisation of the web client; new sentences use sentence case.
- Button labels are verbs: `Save Changes`, `Remove`, `Keep editing`. Dialog confirm buttons name the effect, and cancel buttons name the safe path (`Cancel`, `Keep editing`, `Keep rental`).
- One retry label: `Try again`.
- Success sentences are short and past tense, with no exclamation marks.
- Test-mode payment wording matches the web client and is not paraphrased. The payment is authorized at payment time and captured at pickup, so the app says "authorized", not "charged".

### Dialog copy

| Dialog | Title | Message | Cancel | Confirm |
| --- | --- | --- | --- | --- |
| Remove photo | Remove profile photo? | Your photo will be removed from your account. | Cancel | Remove |
| Discard changes | Discard changes? | Your unsaved changes will be lost. | Keep editing | Discard |

## Accessibility

- Banners and state views are live regions or announce through `Semantics(liveRegion: true)`.
- Every tappable control is at least 48 x 48 dp and has a label.
- Text meets Flutter's `textContrastGuideline` in light and dark.
- Animations respect `MediaQuery.disableAnimations`: the field error height, scrolling a result into view and the tab scroll.
- Layouts work in landscape and on wide screens: list headers scroll with the list, content is capped at a readable width, and bottom actions respect the gesture inset.

[`test/accessibility/gallery_accessibility_test.dart`](../test/accessibility/gallery_accessibility_test.dart) enforces the tap-target, label and contrast guidelines on every dev gallery state in light and dark, and checks that every state has no overflow at text scale 2.0 and in landscape. See [Testing](TESTING.md#test-layers).
