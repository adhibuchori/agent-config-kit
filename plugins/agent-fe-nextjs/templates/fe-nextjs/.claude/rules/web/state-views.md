---
paths:
  - 'src/components/**/*.tsx'
  - 'src/app/**/*.tsx'
  - 'src/hooks/**/*.ts'
---

# STATE — Empty and Error State Standard

A list or a screen that comes back empty, or does not come back at all, says so with a designed
block: a picture, a title, what to do next and a way out. Never one grey sentence where the content
would have been.

Optional module: a repo that does not adopt it deletes this file, `src/components/ui/state-view.tsx`,
`src/components/ui/state-art.tsx` and their test together.

## The four outcomes

- **V1** Everything fetched has four outcomes, and each is built on purpose: waiting (a
  placeholder), data, **empty** and **error**. A screen that handles two of them is unfinished,
  however good the data view looks.
- **V2** Empty and error render through `StateView` (`src/components/ui/state-view.tsx`). A bare
  `<p>`, a toast, or the placeholder left on screen is not a state.
- **V3** Three kinds, never mixed. `empty`: nothing exists yet. `no-match`: a search or a filter
  hides what exists. `error`: the request failed. "No results" over a failed request tells someone
  who has data that they have none, and "nothing yet" over an active filter hides the filter that
  caused it.
- **V4** The empty state appears only on an empty answer, never while the request is in flight, and
  the error state outranks both.

## What the block says

- **V5** The title says what happened, in the reader's words. The description says what to do
  next. Neither repeats the other, and both are one sentence where one is enough.
- **V6** No "Oops", no "Something went wrong" on its own, no status code, no raw error message.
  The reader needs the consequence and the way out, not the cause.
- **V7** The action is the way out, named as a verb. `error` offers a retry that calls the query's
  own refetch: an error with no retry is a dead end. `no-match` offers the reset of what narrowed
  the list. `empty` offers the create action when the screen has one, and nothing when the way
  forward is elsewhere on the screen.
- **V8** Copy lives in the message files with the rest of the UI text, in every locale the app
  ships.

## Where it sits

- **V9** `variant="panel"` inside a page region, in the place of what it stands for. `variant="plain"`
  for a whole route: `error.tsx`, `not-found.tsx`.
- **V10** The controls that could change the outcome stay on screen. An empty or no-match list
  keeps its search box and its filters where they were, so the reader can change them; only the
  list is replaced.
- **V11** The picture is decorative and hidden from assistive technology; the title carries the
  meaning. An `error` block is announced as an alert, the other two as a status. `StateView` does
  both: do not add a second role around it.

## The pictures

- **V12** One picture per kind, the same three across the app, so a reader learns them once.
  `state-art.tsx` ships three line drawings to start from. Replace them with your own illustrations
  by passing `art`, or by editing that file: a picture that belongs to your product is the point.
