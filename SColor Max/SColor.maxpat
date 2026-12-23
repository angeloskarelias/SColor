{
 "patcher": {
  "fileversion": 1,
  "appversion": {
   "major": 8,
   "minor": 6,
   "revision": 0,
   "architecture": "x64",
   "modernui": 1
  },
  "classnamespace": "box",
  "rect": [
   100,
   100,
   896,
   790
  ],
  "openinpresentation": 1,
  "default_fontsize": 12.0,
  "default_fontname": "Arial",
  "gridsize": [
   15,
   15
  ],
  "boxes": [
   {
    "box": {
     "id": "js",
     "maxclass": "jsui",
     "patching_rect": [
      30,
      220,
      850,
      700
     ],
     "presentation": 1,
     "presentation_rect": [
      0,
      0,
      850,
      700
     ],
     "filename": "SColor.js",
     "numinlets": 1,
     "numoutlets": 1,
     "outlettype": [
      ""
     ],
     "parameter_enable": 0
    }
   },
   {
    "box": {
     "id": "c0",
     "maxclass": "comment",
     "patching_rect": [
      30,
      10,
      760,
      20
     ],
     "text": "SColor v2 for Max/MSP. Click the buttons and number boxes, or use the keys T S R E K, A (Auto), F (Fade), + and - (performers).",
     "numinlets": 1,
     "numoutlets": 0
    }
   },
   {
    "box": {
     "id": "key",
     "maxclass": "newobj",
     "patching_rect": [
      30,
      40,
      50,
      22
     ],
     "text": "key",
     "numinlets": 0,
     "numoutlets": 4,
     "outlettype": [
      "int",
      "int",
      "int",
      "int"
     ]
    }
   },
   {
    "box": {
     "id": "pk",
     "maxclass": "newobj",
     "patching_rect": [
      30,
      75,
      80,
      22
     ],
     "text": "pack 0 0 0",
     "numinlets": 3,
     "numoutlets": 1,
     "outlettype": [
      ""
     ]
    }
   },
   {
    "box": {
     "id": "pp",
     "maxclass": "newobj",
     "patching_rect": [
      30,
      110,
      110,
      22
     ],
     "text": "prepend keypress",
     "numinlets": 1,
     "numoutlets": 1,
     "outlettype": [
      ""
     ]
    }
   }
  ],
  "lines": [
   {
    "patchline": {
     "source": [
      "key",
      3
     ],
     "destination": [
      "pk",
      2
     ]
    }
   },
   {
    "patchline": {
     "source": [
      "key",
      2
     ],
     "destination": [
      "pk",
      1
     ]
    }
   },
   {
    "patchline": {
     "source": [
      "key",
      0
     ],
     "destination": [
      "pk",
      0
     ]
    }
   },
   {
    "patchline": {
     "source": [
      "pk",
      0
     ],
     "destination": [
      "pp",
      0
     ]
    }
   },
   {
    "patchline": {
     "source": [
      "pp",
      0
     ],
     "destination": [
      "js",
      0
     ]
    }
   }
  ]
 }
}