/// [skip]
// help: the documentation in the document. Compiling it runs every example
// in the doc comments.
#import "/src/zero-fit.typ": *
#set page(width: 18cm, height: auto, margin: 1cm)

#help()
#for name in (
  "display",
  "average",
  "help",
  "display.plot(info-table)",
  "zfit.regression.power",
  "zero-fit.map",
) {
  assert.eq(type(help(name)), content, message: name)
}
