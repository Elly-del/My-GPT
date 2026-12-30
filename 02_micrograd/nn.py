import random

from engine import Value

a = Value(2.0)
b = a * a
c = b + b + b
c.backward()
print(a.grad)

x = Value(3.0)
y = (x - 1) ** 2
y.backward()
print(x.grad)

n = Value(0.8813735870195432)
o = n.tanh()
o.backward()
print(n.grad)

squares = [k * k for k in range(4)]
print(squares)
names = ["a", "b", "c"]
values = [2, -3, 10]
for name, value in zip(names, values):
    print(name, value)
print(random.uniform(-1, 1))


class Neuron:
    def __init__(self, nin):
        self.w = [Value(random.uniform(-1, 1)) for _ in range(nin)]
        self.b = Value(random.uniform(-1, 1))

    def __call__(self, x):
        act = self.b
        for wi, xi in zip(self.w, x):
            act += wi * xi
        return act.tanh()


h = Neuron(2)
h.w = [Value(-3.0), Value(1.0)]
h.b = Value(6.8813735870195432)
print(h([2.0, 0.0]))


class Layer:
    def __init__(self, nin, nout):
        self.neurons = [Neuron(nin) for _ in range(nout)]

    def __call__(self, x):
        return [neurone(x) for neurone in self.neurons]


random.seed(42)
layer = Layer(3, 4)
print(layer([2.0, 3.0, -1.0]))


class MLP:
    def __init__(self, nin, nouts):
        self.layers = []
        for nout in nouts:
            self.layers.append(Layer(nin, nout))
            nin = nout

    def __call__(self, x):
        for layer in self.layers:
            x = layer(x)
        return x
