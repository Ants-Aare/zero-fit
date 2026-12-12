// expect: `guess` must be a dictionary
#import "/src/zero-fit.typ": *
#regression.linear((1, 2, 3), (1, 2, 4), guess: (1, 2))
