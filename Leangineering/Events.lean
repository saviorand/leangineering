import Leangineering.Views

/-!
# Events

A small, static event page for the Vienna Lean meetup. Registration stays on Luma; this page is the
canonical link to share from the site and from LinkedIn.
-/

namespace Leangineering.Views

open Html

/-- The public Luma event page, rather than the manage URL. -/
def viennaEventUrl : String := "https://luma.com/3075kvc9"

/-- The Vienna meetup's canonical page. -/
def viennaEventPage (mode : Mode) : String :=
  layout "Vienna Lean Meetup: Leangineering"
    "An informal Vienna Lean meetup on 18 January 2027 at fiskaly." (mode := mode)
    (preview := some { title := "Vienna Lean Meetup"
                       path := "events/vienna-lean-meetup/"
                       image := "vienna-lean-meetup.png" }) [
    div [
      h1 [ "Vienna Lean Meetup" ],
      p [ "Monday 18 January 2027 · 16:00–18:00 · Vienna" ] { class_ := "venue" }
    ] { class_ := "title-block" },
    div [
      h2 [ "Abstract" ] { class_ := "abstract-title" },
      p [ "An informal gathering for people interested in Lean, dependent types, formal methods, and software verification." ],
      p [ "Maths, software, or just curious — all welcome." ]
    ] { class_ := "abstract" },
    section_ [
      sectionHeading 1 [ "Details" ],
      figure [
        (img { src := "static/blog/vienna-lean-meetup.png",
               alt := "Leangineer Vienna Lean Meetup cover" } : Node .flow),
        figcaption [ p [ "Vienna Lean Meetup · 18 January 2027" ] ]
      ],
      p [ "When: Monday 18 January 2027, 16:00–18:00 (Vienna time)." ],
      p [ "Where: fiskaly, Mariahilfer Str. 36, 1070 Wien. ",
          a { href := "https://maps.app.goo.gl/iN2QBexNdwhEU7nM9" } [ "Map" ], "." ],
      p [ "Format: informal intros, open chat, and optional short demos." ],
      p [ a { href := viennaEventUrl, class_ := "button" } [ "Register on Luma" ] ],
      p [ "Please register by Thursday 14 January. If your plans change, update your RSVP." ]
    ] { class_ := "post" },
    p [ "Independent community event; not affiliated with or endorsed by Lean FRO." ] { class_ := "note" }
  ]

end Leangineering.Views
