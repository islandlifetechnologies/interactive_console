Read through this entire instruction set and generate a PLAN.md for building the package inside of this project. This plan must include how to build things in tasks that can be tracked by PROGRESS.md so that if an agent is interrupted, the already completed tasks do not have to be revisited. Be sure with each task to always update the PROGRESS.md. This application must utilize the Dart programming language.

First, read the run_builder application's use of an interactive console. This package is to create an a reusable interactive console htat other applications can easily utilize.

The goal of this package is to follow the compostable layout engine similar to jaspr and Flutter. It should utilize Widget as the base class and the widget should have a build function that accepts a BuildContext and returns a Widget. The BuildContext will need to be defined as part of the plan for what the widget needs to build the interactive screen. It will, at minimum, contain the console's current width and height when the build runs and may contain any other information such as the current line or column to build against.

At the core, there should be at least the following widgets:

- Scaffold that accepts a child content, a header, and a footer.
- A Row widget that takes children and lays them out vertically.
- A Column widget that takes children and lays them out horizontally.
- A ScrollView widget that allows the console to scroll vertically.
- A ConstrainedBox widget that allows for the ability to constrain the size of the child vertically and horizontally.
- A text widget that accepts a foreground and background color, a max width, a max height, the style (bold / italic), and the text. The text should also accept an alignment enum of leading, center, and trailing and render the text appropriately.
- A Table widget that accepts a list of strings and lays them out in a table where each column is an equal width. For this, accept a size enum of min (only utilizes the width necessary) and a max (fills the entire available width). Also a spacing enum that when the size is max defines how to define the space between the columns. It should accept the values of same (each column get the same number of spaces added), or proportional where the column's space is proportional to its content width vs the other columns.
- A ChoiceList widget that accepts a list of items and allows the user to select one of them. Accept a groupName optional string where choices with the same groupName are considered a radio group and only one can be selected at a time. If the groupName is not provided, then all choices are independent of each other. It should accept a selected value and a callback function that is called when a choice is selected or unselected. This should accept a child widget that will be used to render the child content for each choice and a required value for each choice that represents the selected value.
- A TextBox widget that accepts a text value, a max width, a max height, and a callback function that is called when the text is changed.
- A Screen widget. This is the core of every screen. It should have a mapping of hotkeys to functions that get called when a hot key is pressed. When navigating between screens, use a Navigator that is stack based so screens can be pushed or popped. Have a "canPop" boolean on the Screen that determines if the screen can be popped off the stack, default it to true, and when set, hotkey the ESC key to popping the screen unless the Screen explicitly defines it to something in it's own hotkey map (even if that something is explicitly null).
- A Dialog that shows a dialog on top of the current screen and accepts a child widget for the dialog content.

Identify other possible widgets from the run_builder application and utilize the run_builder application to guide the implementations of the these wigets.

In the plan provide suggestions for widgets as well as a high level implementation detail. Include proposed dependencies in the plan.
