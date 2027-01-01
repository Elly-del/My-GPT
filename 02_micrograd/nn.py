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

    def parameters(self):
        return [self.b] + self.w


h = Neuron(2)
h.w = [Value(-3.0), Value(1.0)]
h.b = Value(6.8813735870195432)
print(h([2.0, 0.0]))


class Layer:
    def __init__(self, nin, nout):
        self.neurons = [Neuron(nin) for _ in range(nout)]

    def __call__(self, x):
        return [neurone(x) for neurone in self.neurons]

    def parameters(self):
        parameter = []
        for neurone in self.neurons:
            parameter += neurone.parameters()
        return parameter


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

    def parameters(self):
        parameter = []
        for layer in self.layers:
            parameter += layer.parameters()
        return parameter


random.seed(42)
mlp = MLP(3, [4, 4, 1])
print(mlp([2.0, 3.0, -1.0]))

xs = [[2.0, 3.0, -1.0], [3.0, -1.0, 0.5], [0.5, 1.0, 1.0], [1.0, 1.0, -1.0]]
ys = [1.0, -1.0, -1.0, 1.0]

ypred = [mlp(x)[0] for x in xs]
print(ypred)
offset = [yp - y for y, yp in zip(ys, ypred)]
print(offset)

loss = sum(o**2 for o in offset)
print(loss)
loss.backward()
w = mlp.layers[0].neurons[0].w[0]
print(w.data, w.grad)
h = 0.0001
w.data -= h * w.grad
ypred = [mlp(x)[0] for x in xs]
print(ypred)
offset = [yp - y for y, yp in zip(ys, ypred)]
print(offset)

loss = sum(o**2 for o in offset)
print(loss)
