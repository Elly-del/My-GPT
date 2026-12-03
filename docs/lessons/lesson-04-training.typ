// Tutor guide for lesson 4. Build from the repo root:
// typst compile docs/lessons/lesson-04-training.typ
#import "template.typ": *

#show: guide.with(
  number: 4,
  title: "A network that learns",
  subtitle: "Value becomes a neuron, a layer and a network. One number says how wrong the network is, and a loop of four lines makes that number small.",
  meta: (
    ("Duration", [About 1 h 50 min, plus homework. It splits cleanly after block 1 if the session runs short.]),
    ("File", [`02_micrograd/nn.py`, new, next to `engine.py`. It imports `Value` from `engine.py`, which keeps the class and nothing else.]),
    ("Before", [Lesson 3 finished: `+=` in every `_backward`, a `backward()` that runs each `_backward` once and in order, `_backward` on `tanh()` and on `__pow__` (lesson 3 homework, item 2). The warm-up starts with four checks that test exactly this. If one fails, repair it first: this lesson cannot work around it.]),
    ("Goals", [The learner writes a neuron, a layer and a network as classes on top of `Value`, counts the parameters, invents a number that measures how wrong the network is, explains why the step goes against the gradient, finds why the gradients must be reset before each `backward()`, and writes the loop that makes four predictions come out right.]),
  ),
)

= The lesson at a glance

*Why this lesson exists.* Lesson 1 ended on a claim from 3Blue1Brown: learning means nudging thousands of knobs so that a cost goes down, and the nudges come from derivatives. Lessons 2 and 3 built the tool that gives the derivative of one number with respect to every other. This lesson builds the three missing pieces around that tool: the knobs (a network), the cost (the loss) and the nudging (the training loop). At the end the learner has written, with no library, everything that happens when a neural network learns. The rest of the path, makemore then GPT, is the same loop with a bigger network, more data, and PyTorch doing the work of `Value`.

*The four moves.*

+ *A network is an expression.* `Neuron`, `Layer` and `MLP` are bookkeeping around the neuron of lesson 3, block 2. There is no new maths in block 1, only new Python: `__call__`, list comprehensions, `zip`, `random`.
+ *The loss is one number for "how wrong".* It is a `Value`, so the network, the examples and the loss form a single graph of about 400 nodes, and one `loss.backward()` gives the slope of the loss with respect to all 41 parameters.
+ *A step.* Every parameter moves a little against its gradient, and the loss goes down. It is step 5 of lesson 3, block 1, with a minus sign.
+ *A loop.* Forward, reset the gradients, backward, step, twenty times. The predictions go from random to nearly right.

*The sentence the learner should be able to say at the end.* A network is a big expression with numbers that can be adjusted; the loss says how wrong it is; `backward()` says how each number changes the loss; a small step against the gradient makes it a little less wrong; repeat.

*Where the session is fragile.*

- *Block 1 is long and the least rewarding.* Three classes and lists of objects, before anything learns. Keep it moving, and be more generous with hints there than in blocks 2 and 3: the classes are scaffolding, while the loss and the step are the ideas of the day and must come from the learner.
- *Every node is now shared.* Each input feeds four neurons and each neuron feeds the whole next layer. The graphs of lesson 3 were trees until its last ten minutes. Any weakness left in `backward()` gives wrong gradients here with no error message, which is what the four checks of the warm-up are for.
- *The numbers are random.* This guide fixes them with `random.seed(42)`, but they match only if the learner's code draws its random numbers in the same order as the target code. What must match is the behaviour: the loss goes down.
- *The forgotten reset does not show.* On this example, training without resetting the gradients goes faster, not slower, apart from one bump at round 2. Watching the loss will not reveal the bug. Block 3, step 3 makes the learner find it by reasoning.
- *"It learned" is a big word for four examples.* The wrap-up asks what the network has really learned. Keep the answer modest.

*What is left out on purpose.* Batches, other losses, other activation functions, the idea of data kept aside to test the network. They come with makemore, where there is enough data for them to mean something.

= How to run this session

The rules from the first three lessons still hold.

- Ask for a prediction before every run.
- Give hints in order, only after a real attempt, and keep your hands off the keyboard.
- The learner reads errors aloud before anyone edits. Every message quoted here was checked on Python 3.14.
- Green boxes are for you. Purple boxes hold the target code of each step, also for you: they show where the learner is heading and help you pick the next hint.

The word "loss" is allowed from block 2, step 2, once the learner has invented one. "Learning rate" comes in block 3, step 2.

Two notes on the numbers and the names.

- The boxes use micrograd's names. Outside `engine.py`, this lesson touches only two attributes of a `Value`: `data` and `grad`. If the learner's class kept another name for `data`, read it in its place everywhere.
- Printed numbers are given with four decimals. The last digits of a gradient can change from one run to the next when `_prev` is a set, because the order of the additions changes.

#table(
  columns: (1fr, auto, auto),
  table.header[*Block*][*Time*][*Where*],
  [Warm-up and file setup], [15 min], [`engine.py`, `nn.py`],
  [1. `Neuron`, `Layer`, `MLP`], [40 min], [`nn.py`],
  [2. The loss], [15 min], [`nn.py`],
  [3. Gradient descent], [30 min], [`nn.py`],
  [4. Wrap-up and commit], [10 min], [`README.md`, terminal],
)

= Warm-up and file setup (15 min)

== Four checks on `Value`

#task[
  Create `02_micrograd/nn.py`. The first `# %%` cell holds two lines, `import random` and `from engine import Value`. The second cell holds the four checks below. The learner predicts each printed number on paper, then runs.
]

```python
# %% Is Value ready for a network?
a = Value(3.0)
b = a + a
b.backward()
print(a.grad)  # 2.0

a = Value(2.0)
b = a * a
c = b + b + b
c.backward()
print(a.grad)  # 12.0

x = Value(3.0)
y = (x - 1.0) ** 2
y.backward()
print(y, x.grad)  # Value(data=4.0) 4.0

n = Value(0.8813735870195432)
o = n.tanh()
o.backward()
print(n.grad)  # 0.4999999999999999
```

#expect[
  On paper: `b` is $2a$, slope 2. `c` is $3a^2$, slope $6a = 12$. `y` is $(x - 1)^2$, slope $2(x - 1) = 4$. The last one is the neuron of lesson 3.

  A wrong number names its cause:
  #table(
    columns: (auto, auto, 1fr),
    table.header[*Check*][*Printed*][*Cause*],
    [1], [`1.0`], [`=` instead of `+=` in `_backward`. Lesson 3, block 3.],
    [1], [`3.0`], [`+=` is in, but `grad` starts at 1 in `__init__` instead of `0.0`.],
    [1], [`0.0`], [`backward()` never sets `self.grad = 1.0`.],
    [2], [`2.0`], [`=` again.],
    [2], [`16.0` or `24.0`, `36.0` if `_prev` is a list], [`backward()` walks the graph by calling itself on each parent, with no list of nodes already seen, so `b._backward` runs more than once. `b` is reached through `b + b` and directly. Lesson 3, block 2, step 3.],
    [3], [`0.0`, or the starting value of `grad`], [`__pow__` has no `_backward`.],
    [4], [`0.0`, or the starting value of `grad`], [`tanh()` has no `_backward`.],
    [4], [`0.2232`], [The `tanh` rule reads the input instead of the output.],
  )
  Several causes at once give other numbers. Repair them in the order of the table.
]

#watch[
  - A `grad` that starts at 1 hides two bugs at a time: a missing `self.grad = 1.0` in `backward()`, and any operation without a `_backward`, whose parents then show a plausible 1. Ask: "Before anyone calls `backward()`, how much of `L` flows through this node?" Nothing yet, so `0.0`.
  - Check 2 is the one that matters most today. In a network nearly every node is used several times, as `b` is here.
  - "I changed `engine.py` and the check prints the same wrong number." Python reads an imported file once per session. Restart the interactive window, then re-run the cells from the top. It will happen again during the lesson, so name it now.
]

== `engine.py` keeps the class only

#ask[When you ran the import cell, what was printed? You did not ask for any `print`.]

#expect[
  Everything the check cells of `engine.py` print. `import` runs the whole file from top to bottom, once. A file meant to be imported holds definitions only. Move the checks of lesson 3 to a file of their own, `02_micrograd/checks.py`, which starts with `from engine import Value, show`. `show` can stay in `engine.py`: it is a definition.
]

#watch[
  - `ModuleNotFoundError: No module named 'engine'`. Python is not looking in `02_micrograd/`. Run `import os; print(os.getcwd())` in a cell: it must end with `02_micrograd`.
  - `print(some_value)` fills the screen. `__repr__` prints the parents, which print their parents. On the loss of block 2 that is about 70,000 characters. A `repr` shows the object's own value, `Value(data=4.0)`. `show` is the tool for looking at parents.
]

= Block 1: `Neuron`, `Layer`, `MLP`

== Step 1: what belongs to a neuron (5 min)

Put the neuron of lesson 3 on the screen:

```python
x1 = Value(2.0)
x2 = Value(0.0)
w1 = Value(-3.0)
w2 = Value(1.0)
b = Value(6.8813735870195432)
o = (x1 * w1 + x2 * w2 + b).tanh()
```

#ask[Five numbers go in. I show the neuron another example. Which numbers change, and which stay?]

#expect[
  `x1` and `x2` change: they come from outside, they are the data. `w1`, `w2` and `b` stay: they are the neuron's own, and they are what learning will adjust. Something that owns numbers and does a computation with them is an object, so a neuron is a class. Its attributes are the weights and the bias; its one behaviour is "given inputs, return an output".
]

== Step 2: three Python tools (5 min)

New syntax goes on unrelated code first, as closures did in lesson 3. Hand this cell over and have each line predicted:

```python
# %% Three tools for lists
squares = [k * k for k in range(4)]  # build a list in one line
print(squares)  # [0, 1, 4, 9]

names = ["a", "b", "c"]
values = [2.0, -3.0, 10.0]
for name, value in zip(names, values):  # walk two lists side by side
    print(name, value)

print(random.uniform(-1, 1))  # a float between -1 and 1, new at every call
```

#ask[Predict the difference between `[random.uniform(-1, 1) for _ in range(3)]` and `[random.uniform(-1, 1)] * 3`.]

#expect[
  The first calls `random.uniform` three times: three different numbers. The second calls it once and repeats the result three times. With objects instead of floats the second form gives three times the same object, which matters in step 3.
]

#ask[`u * 2` runs `u.__mul__(2)`. `print(u)` runs `u.__repr__()`. For an object `n`, what could `n(x)` run?]

#expect[
  `n.__call__(x)`. Parentheses after an object are one more operator a class can define. Try it on a toy before the task:
  ```python
  class Doubler:
      def __call__(self, x):
          """Called by d(x): return twice x."""
          return 2 * x

  d = Doubler()
  print(d(5))  # 10: d(5) runs d.__call__(5)
  ```
]

== Step 3: `Neuron` (10 min)

#task[
  A class `Neuron`. `Neuron(nin)` creates `nin` weights in a list `self.w` and one bias `self.b`, each a `Value` drawn at random between -1 and 1. `n(x)` takes a list of `nin` numbers and returns one `Value`: `tanh` of the weighted sum plus the bias. Check it on the neuron of lesson 3, with the weights set by hand:
]

```python
# %% Check: the neuron of lesson 3, as an object
n = Neuron(2)
n.w = [Value(-3.0), Value(1.0)]
n.b = Value(6.8813735870195432)
print(n([2.0, 0.0]))  # Value(data=0.7071067811865476)
```

#hints[
  + "In lesson 3 you wrote `x1 * w1 + x2 * w2 + b`. Now there are `nin` products instead of two. Which tool walks two lists side by side?"
  + "Start from the bias and add one product at a time, in a loop."
  + "`wi * xi`: one is a `Value`, the other a float. Does your class accept both orders?"
]

#watch[
  - `TypeError: 'Neuron' object is not callable`. `__call__` is missing or misspelled.
  - `self.w = [Value(random.uniform(-1, 1))] * nin`. One `Value`, `nin` times. Nothing fails now, but in block 3 the weights of a neuron would all move together. `n.w[0] is n.w[1]` prints `True`. Ask the question of step 2 again.
  - `n([2.0])` on a neuron with two inputs gives a number and no error. `zip` stops at the end of the shorter list. Show it once.
  - `TypeError: 'float' object is not iterable`. `n(2.0)` instead of `n([2.0, 0.0])`: the inputs go in as one list.
  - `TypeError: unsupported operand type(s) for +: 'int' and 'Value'`, with `sum(...)`. `sum` starts from the integer 0 and computes `0 + Value`, which needs `__radd__`. It is the `2 * u` puzzle of lesson 1.
]

#target[
  ```python
  class Neuron:
      def __init__(self, nin):
          self.w = [Value(random.uniform(-1, 1)) for _ in range(nin)]
          self.b = Value(random.uniform(-1, 1))

      def __call__(self, x):
          act = self.b
          for wi, xi in zip(self.w, x):
              act = act + wi * xi
          return act.tanh()
  ```
  A loop with `append` in `__init__` is just as right. So is the video's one-liner, `sum((wi * xi for wi, xi in zip(self.w, x)), self.b)`. The numbers of this guide assume the weights are drawn before the bias.
]

== Step 4: `Layer` (8 min)

#ask[A layer is several neurons that all read the same inputs. `Layer(3, 4)` has 3 inputs and 4 neurons. How many weights? How many biases? What does `layer(x)` return?]

#expect[$4 times 3 = 12$ weights, 4 biases, and a list of 4 `Value` objects, one per neuron.]

#task[
  A class `Layer`. `Layer(nin, nout)` creates `nout` neurons in a list `self.neurons`. `layer(x)` returns the list of their outputs.
]

#target[
  ```python
  class Layer:
      def __init__(self, nin, nout):
          self.neurons = [Neuron(nin) for _ in range(nout)]

      def __call__(self, x):
          return [n(x) for n in self.neurons]
  ```
  ```python
  # %% Check: four neurons on the same three inputs
  random.seed(42)
  layer = Layer(3, 4)
  print(layer([2.0, 3.0, -1.0]))  # four Values: -0.9835, 0.3762, -0.9881, -0.9992
  ```
]

#watch[
  `[Neuron(nin)] * nout`: the trap of step 3, one level up. The four outputs are then equal.
]

== Step 5: `MLP` (12 min)

#task[
  On paper, draw the network `MLP(3, [4, 4, 1])`: 3 inputs, a layer of 4 neurons, another layer of 4, a last layer of 1. It is the picture from 3Blue1Brown, smaller.
]

#ask[What goes into the second layer? Those are `Value` objects, not floats. Does `Neuron.__call__` need to change?]

#expect[
  The four outputs of the first layer. Nothing changes: `wi * xi` is `Value * Value` instead of `Value * float`, and `__mul__` handles both. The graph simply keeps growing from layer to layer.
]

#ask[Count the weights and biases of the whole network. Keep the paper.]

#expect[
  $3 times 4 + 4 = 16$, then $4 times 4 + 4 = 20$, then $4 + 1 = 5$: 41 in total. The network of the 3Blue1Brown video had 13,002. Block 3 checks the 41 in code.
]

#task[
  A class `MLP`. `MLP(nin, nouts)` takes the number of inputs and the list of layer sizes, and creates the layers in a list `self.layers`. `net(x)` feeds `x` through every layer in turn.
]

#hints[
  + "The first layer is `Layer(3, 4)`. What are the two numbers for the second? For the third?"
  + "Write the list `[3, 4, 4, 1]`. Each layer takes two neighbours in it."
  + "In `__call__`, what is the input of the second layer? You may reuse the variable `x`."
]

#target[
  ```python
  class MLP:
      def __init__(self, nin, nouts):
          sizes = [nin] + nouts
          self.layers = [Layer(sizes[i], sizes[i + 1]) for i in range(len(nouts))]

      def __call__(self, x):
          for layer in self.layers:
              x = layer(x)
          return x
  ```
  ```python
  # %% The network on one example
  random.seed(42)  # the same "random" network at every run
  net = MLP(3, [4, 4, 1])
  print(net([2.0, 3.0, -1.0]))  # Value(data=0.6994093620224068)
  ```
]

#expect[
  One number between -1 and 1. `0.6994` needs `random.seed(42)` on the line before `MLP(...)` and the drawing order of the target code; any other order gives another number, just as right. What must hold: re-running the cell prints the same number, and without the seed line it changes at every run. The seed starts the formula that produces the "random" numbers, so a bug seen once can be seen again.
]

#watch[
  - `[Value(data=0.6994093620224068)]`, a list of one. The last layer has one neuron and `Layer` returns a list. Ask: "What should a layer with a single neuron hand back?" The fix is two lines in `Layer.__call__`: `outs = [n(x) for n in self.neurons]`, then `return outs[0] if len(outs) == 1 else outs`. If it is left as is, block 2 stops on `unsupported operand type(s) for -: 'list' and 'float'`.
  - `TypeError: can only concatenate list (not "int") to list`. `MLP(3, 4)` instead of `MLP(3, [4])`.
]

#ask[`net([2.0, 3.0, -1.0])` is a `Value`. What is under it?]

#expect[
  The whole computation: 126 nodes with the target code, a few more or less depending on how the sum is written. Too many for `show`, but `backward()` does not mind.
]

= Block 2: the loss

== Step 1: four examples (3 min)

Hand over the data. It is the video's.

```python
# %% Four examples: three numbers in, one number wanted out
xs = [
    [2.0, 3.0, -1.0],
    [3.0, -1.0, 0.5],
    [0.5, 1.0, 1.0],
    [1.0, 1.0, -1.0],
]
ys = [1.0, -1.0, -1.0, 1.0]  # the wanted outputs
```

#task[
  Build `ypred`, the list of the network's outputs on the four examples, and compare it with `ys` by eye.
]

#expect[
  `0.6994`, `0.5026`, `0.6932`, `0.8755`, against 1, -1, -1, 1. The first and the last are on the right side; the two in the middle are badly wrong. The network is random, nothing has been learned.
]

#target[
  ```python
  ypred = [net(x) for x in xs]
  print(ypred)
  ```
]

== Step 2: one number for "how wrong" (7 min)

#ask[I change one weight and the four predictions all move a little. Is the network better or worse? You need one number that says how wrong the four predictions are, so that "better" means "that number went down". Propose one.]

#expect[
  Let the learner propose, and test each proposal on a case.
  - *The sum of the differences* `yp - y`. Predictions 0, 0, -1, 1 give differences -1, 1, 0, 0, which sum to 0: a wrong network gets a perfect score. Errors must not cancel.
  - *The sum of the absolute values.* It works. `Value` has no `abs` yet, so keep the idea and move on.
  - *The sum of the squares.* Zero only when the four predictions are right, never negative, and a prediction twice as far costs four times as much. `**` already exists.
  Now give the word: this number is the loss. 3Blue1Brown called it the cost.
]

#task[
  Compute `loss` from `ypred` and `ys`. Before running: is it a float or a `Value`? Between which two numbers can it be?
]

#expect[
  A `Value`, between 0 and 16, since each of the four terms is at most $(1 - (-1))^2 = 4$. With the seed: `Value(data=5.2305)`, the sum of `0.0904`, `2.2579`, `2.8668` and `0.0155`. The two wrong predictions carry nearly all of it.
]

#watch[
  - `TypeError: unsupported operand type(s) for -: 'float' and 'Value'`. `y - yp`, and `Value` has no `__rsub__`. Write `yp - y`: the square gives the same number. `__rsub__` is homework.
  - `TypeError: unsupported operand type(s) for -: 'list' and 'float'`. `Layer` returns a list of one. See block 1, step 5.
  - `loss` is a float. A `.data` was used on the way, and the graph is cut. Ask: "Can a float remember where it came from?"
]

#target[
  ```python
  # %% The loss: the sum of the squared errors
  loss = sum((yp - y) ** 2 for yp, y in zip(ypred, ys))
  print(loss)  # Value(data=5.230517512042234)
  ```
  A loop that starts from `Value(0.0)` and adds one squared error per turn is just as right.
]

== Step 3: one graph, 41 slopes (5 min)

#ask[`loss` is a `Value`. What are the leaves of its graph? What will `loss.backward()` write in the `grad` of the first weight of the first neuron?]

#expect[
  The leaves are the 41 parameters and the numbers of the examples. The `grad` of a weight will hold $partial "loss" \/ partial "weight"$: how much the total error changes when that one weight goes up a little.
]

#task[
  Call `loss.backward()`. Print the `data` and the `grad` of `net.layers[0].neurons[0].w[0]`. Then check that gradient the lesson 2 way.
]

#hints[
  + "The lesson 2 way: nudge the input by `h`, compute the output again, divide the change by `h`."
  + "After `w.data += h`, is `loss` up to date? Who computed it, and from what?"
]

#expect[
  `0.2789` and `-1.3723`. Raising this weight lowers the loss. The nudge with `h = 0.0001` gives `-1.3719`: the same slope, at the price of a full recomputation of `ypred` and `loss`. That recomputation has a name, the forward pass, and block 3 needs it at every round.

  The graph under `loss` has 398 nodes. One `backward()` gave the 41 slopes at once. The lesson 2 way needs one forward pass per parameter: 41 here, billions for a GPT.
]

#target[
  ```python
  # %% One gradient, checked by nudging
  loss.backward()
  w = net.layers[0].neurons[0].w[0]
  print(w.data, w.grad)  # 0.2789 -1.3723

  h = 0.0001
  w.data += h
  ypred2 = [net(x) for x in xs]  # forward pass again
  loss2 = sum((yp - y) ** 2 for yp, y in zip(ypred2, ys))
  print((loss2.data - loss.data) / h)  # -1.3719
  w.data -= h  # put the weight back
  ```
]

#watch[
  Every gradient is `0.0` after `loss.backward()`. One operation on the way has no `_backward`. The four checks of the warm-up say which.
]

= Block 3: gradient descent

== Step 1: all the parameters in one list (8 min)

#ask[You want to nudge every weight and every bias. How do you reach them all?]

#expect[
  `net.layers[0].neurons[0].w[0]`, then 40 more lines. The network should be able to hand over its parameters as one flat list. Each class knows only its own: a neuron its weights and bias, a layer its neurons, the network its layers.
]

#task[
  A method `parameters()` on `Neuron`, `Layer` and `MLP`, returning a flat list of `Value` objects. Check `len(net.parameters())` against the count on paper.
]

#hints[
  + "What does `[1, 2] + [3]` give?"
  + "For a layer: ask each neuron for its list, and glue the lists end to end."
]

#watch[
  - `len` prints `3` for the network, or `4` for a layer. `append` put each list inside the big list instead of gluing it. Later it fails with `AttributeError: 'list' object has no attribute 'data'`. Compare `a.append([3])` and `a += [3]` on a toy list.
  - `AttributeError: 'MLP' object has no attribute 'parameters'`. `net` was built before the class cell was re-run, so it is an object of the old class. Lesson 1's recurring trap: re-run the network cell.
  - The list holds copies: `[Value(w.data) for w in self.w]`, or the floats themselves. Nudging a copy leaves the network as it was, and the loss never moves. `net.parameters()[0] is net.layers[0].neurons[0].w[0]` must print `True`.
]

#target[
  ```python
      # in Neuron
      def parameters(self):
          return self.w + [self.b]

      # in Layer
      def parameters(self):
          params = []
          for n in self.neurons:
              params += n.parameters()
          return params

      # in MLP: the same four lines, over self.layers
  ```
  Then re-run the cells from the network down, `loss.backward()` included, and `print(len(net.parameters()))` gives `41`.
]

== Step 2: one step (8 min)

#ask[The `grad` of some parameter is positive. To make the loss smaller, does its `data` go up or down?]

#expect[
  Down. A positive gradient means "up makes the loss bigger". Every parameter moves against its gradient. In lesson 3 the step went along the gradient, to push `L` up.
]

#task[
  With the gradients of block 2 still in place, move every parameter by `0.05` times its gradient, in the right direction. Then `print(loss)`. Predict first: lower, higher or the same?
]

#expect[
  The same, `5.2305`, and that is the trap. `loss` is the `Value` computed from the old parameters; nothing recomputes it. After a new forward pass it prints `2.7047`.

  The `0.05` decides how far each step goes. Its name is the learning rate.
]

#target[
  ```python
  # %% One step downhill
  for p in net.parameters():
      p.data -= 0.05 * p.grad
  ```
  Then the two lines of the forward pass again, `ypred` and `loss`.
]

#watch[
  - The loss goes up to `7.3353`. `+=` instead of `-=`: a step uphill.
  - The loss is still `5.2305` after a real forward pass. The parameters did not move: `parameters()` returns copies, or every gradient is `0.0`.
]

== Step 3: again, and what goes wrong (8 min)

#task[
  Re-run the network cell to start fresh. Then run the forward pass and `loss.backward()` twice in a row, with no step in between, printing the `grad` of the first weight after each `backward()`. The weights do not move between the two. Predict the two numbers.
]

#expect[
  `-1.3723`, then `-2.7445`: exactly twice. A third run gives `-4.1168`. The loss is the same each time, `5.2305`, and yet its slope seems to grow.
]

#hints[
  + "Which line of `engine.py` writes into `grad`? With `=` or with `+=`? Why did lesson 3 need `+=`?"
  + "Who puts `grad` back to zero?"
]

#expect[
  Each `_backward` adds to `grad`, and nobody resets it. The parameters live from one round to the next, so their gradients pile up, and each step would use the sum of all the gradients since the start instead of the slope of the current loss. The fix: set `p.grad = 0.0` on every parameter before each `backward()`.
]

#ask[The graph has 398 nodes and each one has a `grad`. Why is it enough to reset 41 of them?]

#expect[
  Every forward pass builds new nodes for everything else, and they are born with `grad = 0.0`. Only the parameters survive from one round to the next.

  For you: on this example the bug makes the loss fall faster. With it, the rounds give `5.2305`, `2.7047`, `2.9925`, `0.6916`, `0.4337`, `0.2183`, `0.0194`. Without it, `5.2305`, `2.7047`, `1.8460`, `1.1775`, `0.8217`, `0.5957`, `0.4312`. So a learner who only watches the loss will not find it, and on a harder problem the same bug makes training fail. Karpathy makes this very mistake in the video and catches it late, near the end of the training chapter (2:01 to 2:14).
]

== Step 4: the loop (6 min)

#task[
  Start from a fresh network. Write a `for` loop of 20 rounds. Each round: forward pass, reset the gradients, `backward()`, step, then print the round and the loss. After the loop, print `ypred` next to `ys`.
]

#expect[
  #table(
    columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto),
    table.header[*Round*][0][1][2][3][4][5][9][19],
    [*Loss*], [5.2305], [2.7047], [1.8460], [1.1775], [0.8217], [0.5957], [0.2461], [0.0903],
  )
  The last `ypred` is `0.8362`, `-0.9059`, `-0.8075`, `0.8675`, against 1, -1, -1, 1. Nobody typed those 41 numbers.
]

#target[
  ```python
  # %% Training: forward, zero, backward, step
  losses = []
  for k in range(20):
      ypred = [net(x) for x in xs]
      loss = sum((yp - y) ** 2 for yp, y in zip(ypred, ys))

      for p in net.parameters():
          p.grad = 0.0
      loss.backward()

      for p in net.parameters():
          p.data -= 0.05 * p.grad

      losses.append(loss.data)
      print(k, loss.data)

  print(ypred)
  ```
]

Plotting is not what this lesson teaches. Hand the cell over:

```python
# %% The loss, round after round
import matplotlib.pyplot as plt

plt.plot(losses)
plt.xlabel("round")
plt.ylabel("loss")
plt.show()
```

#ask[If a small step works, a big one should work faster. Fresh network, learning rate `0.5`. Predict, then run.]

#expect[
  With the target code and the seed, the loss jumps to `7.9966` at round 1 and stays there. The four predictions are all close to -1, so the two examples that want +1 are off by 2 each: $4 + 4 = 8$. The step was so long that it threw the weights far away, to a place where every `tanh` is flat. Lesson 3 said why that is a dead end: the `tanh` rule multiplies by $1 - t^2$, which is nearly 0 when $t$ is close to $plus.minus 1$. The largest gradient is then `0.0068`, against `3.6401` at the start, so the following steps barely move anything.

  Another network may survive `0.5`. Raise the rate until it breaks. With `0.001` the opposite happens: after 20 rounds the loss is still `3.9799`. The learning rate is found by trying.
]

= Block 4: wrap-up and commit

#ask[The two questions of lesson 1: what does learning change inside the network? Why do we need derivatives?]

#expect[
  It changes the 41 numbers, and nothing else: the code of the network is the same before and after. The derivatives say, for each of the 41 and all at once, which way to move it so that the loss goes down. Compare with what the learner answered in lesson 1.
]

#ask[The loss is `0.09`. Has the network understood something?]

#expect[
  It has found 41 numbers that make four examples come out nearly right. Nobody gave it a rule and nobody asked it for one. Try `net([1.0, 2.0, 3.0])`: it answers, here `-0.8811`, and nothing says whether that is right, because nothing says what "right" means for a fifth example. What a network does on examples it has never seen is the real question of the field, and makemore comes back to it.
]

#ask[What would have to change for a network that writes text?]

#expect[
  The inputs become characters turned into numbers, the wanted output becomes the next character, the loss is another formula, and there are many more parameters. The loop keeps its four lines: forward, zero, backward, step.
]

```bash
git add 02_micrograd/engine.py 02_micrograd/nn.py 02_micrograd/checks.py
git commit -m "micrograd: a network, a loss, and a training loop on four examples"
git push
```

Then a few sentences in the `README.md` journal, committed too.

= Homework

+ Watch the #link("https://www.youtube.com/watch?v=VMj-3S1tku0")[micrograd video] from 1:44 to 2:17. It replays today's lesson with the same four examples. Listen for the English words: neuron, layer, forward pass, loss, parameters, learning rate, zero grad. Spot the moment Karpathy finds the bug of block 3, step 3.
+ `__rsub__`, so that `1.0 - Value(3.0)` gives `Value(data=-2.0)`. Then write the loss with `y - yp` and check that it prints the same number.
+ The learning rate. From a fresh network each time, 20 rounds with `0.001`, `0.01`, `0.05`, `0.1`, `0.2`, `0.5`. Write down the last loss of each run and plot two of the curves. With the seed: `3.9799`, `0.7519`, `0.0903`, `0.0365`, `0.0113`, `7.9521`. At `0.1` and `0.2` the loss goes up on some rounds before it comes down.
+ How small can the network be? `MLP(3, [2, 1])`, then `MLP(3, [1])`, a single neuron with 4 parameters, 200 rounds each. Both get under `0.01`. What does that say about the four examples?
+ The same start for everyone. Create the network, set every parameter to `0.5`, train 20 rounds, then print the weights of the four neurons of the first layer. They are identical, `0.4981`, `0.5003`, `0.4987` for each neuron, and the loss, `7.8863` at the start, stalls near 4: `4.0105` at round 19. Explain why four neurons that start equal stay equal. Then try `0.0` everywhere: the loss stays at exactly `4.0` and every gradient is `0.0`. Explain it for one weight of the last layer.
+ Optional: the video from 1:39 to 1:44, the neuron of lesson 3 in PyTorch. Watch only; PyTorch is installed in the next lesson.

Next: `03_makemore/`. PyTorch takes over the work of `Value`, with the same `.data`, `.grad` and `.backward()`, and the four examples become about 32,000 names.

#pagebreak()

= Appendix: a reference solution

Show this only after the lesson, next to the learner's own file, and go through the differences together.

```python
# %% The classes
import random

from engine import Value


class Neuron:
    """One neuron: a weight per input, a bias, and tanh on top."""

    def __init__(self, nin):
        """Called by Neuron(3): three random weights and a random bias."""
        self.w = [Value(random.uniform(-1, 1)) for _ in range(nin)]
        self.b = Value(random.uniform(-1, 1))

    def __call__(self, x):
        """Called by n(x): tanh(w1*x1 + w2*x2 + ... + b), as a Value."""
        act = self.b
        for wi, xi in zip(self.w, x):
            act = act + wi * xi  # one more product on the pile
        return act.tanh()

    def parameters(self):
        """The Values this neuron owns: its weights, then its bias."""
        return self.w + [self.b]


class Layer:
    """Several neurons that all read the same inputs."""

    def __init__(self, nin, nout):
        """Called by Layer(3, 4): four neurons with three inputs each."""
        self.neurons = [Neuron(nin) for _ in range(nout)]

    def __call__(self, x):
        """One output per neuron; a lone output comes out of its list."""
        outs = [n(x) for n in self.neurons]
        return outs[0] if len(outs) == 1 else outs

    def parameters(self):
        """The parameters of every neuron, in one flat list."""
        params = []
        for n in self.neurons:
            params += n.parameters()  # glue the lists, do not nest them
        return params
```

The file continues:

```python
class MLP:
    """Layers in a row: the outputs of one are the inputs of the next."""

    def __init__(self, nin, nouts):
        """Called by MLP(3, [4, 4, 1]): layers 3->4, 4->4 and 4->1."""
        sizes = [nin] + nouts
        self.layers = [Layer(sizes[i], sizes[i + 1]) for i in range(len(nouts))]

    def __call__(self, x):
        """Feed x through every layer in turn."""
        for layer in self.layers:
            x = layer(x)
        return x

    def parameters(self):
        """The parameters of every layer, in one flat list."""
        params = []
        for layer in self.layers:
            params += layer.parameters()
        return params


# %% Four examples and a fresh network
xs = [
    [2.0, 3.0, -1.0],
    [3.0, -1.0, 0.5],
    [0.5, 1.0, 1.0],
    [1.0, 1.0, -1.0],
]
ys = [1.0, -1.0, -1.0, 1.0]  # the wanted outputs

random.seed(42)  # the same "random" network at every run
net = MLP(3, [4, 4, 1])
print(len(net.parameters()))  # 41

# %% Training: forward, zero, backward, step
losses = []
for k in range(20):
    # forward pass: a new graph, from the current parameters to the loss
    ypred = [net(x) for x in xs]
    loss = sum((yp - y) ** 2 for yp, y in zip(ypred, ys))

    # backward pass: the gradients of this loss, and only this one
    for p in net.parameters():
        p.grad = 0.0
    loss.backward()

    # step: every parameter moves a little against its gradient
    for p in net.parameters():
        p.data -= 0.05 * p.grad

    losses.append(loss.data)
    print(k, loss.data)  # 5.2305 at round 0, 0.0903 at round 19

print(ypred)  # close to 1, -1, -1, 1
```

== Points to compare

#ask[`parameters()` returns `self.w + [self.b]`, a new list at every call. Yet `p.data -= ...` on that list changes the network. Why?]

#expect[
  The list is new, the objects in it are not. Each `p` is the very `Value` that the neuron keeps in `self.w`, so changing `p.data` changes the weight the neuron will use at the next forward pass. A list of `Value(w.data)` would hold strangers with the same numbers.
]

#ask[The gradients are reset just before `backward()`. Would it work just after the step instead?]

#expect[
  Yes. What matters is that a reset happens between two calls to `backward()`. Before `backward()` is the safer habit, because the reset then sits next to the line that needs it.
]

#ask[In `MLP.__call__`, the variable `x` is first a list of floats and then a list of `Value` objects. Is that a problem?]

#expect[
  Not for Python, and not for `Neuron.__call__`, which only multiplies and adds. It is the same freedom that lets `Value(2.0) + 3` work: every operation wraps plain numbers on the way in.
]

#ask[The loop prints the loss computed before the step of the same round. Is the last printed loss the loss of the final network?]

#expect[
  No, it is one step behind: `0.0903` is the loss of the network before its twentieth step. A forward pass after the loop gives `0.0845`. The same holds for the `ypred` printed after the loop.
]
