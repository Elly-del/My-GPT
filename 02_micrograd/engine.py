import math


class Value:
    def __init__(self, vlr, _prev=None, op="", label=""):
        self.data = vlr
        self._prev = _prev
        self._op = op
        self.label = label
        self.grad = 0.0
        self._backward = lambda: None

    def __repr__(self):
        # return "Value(data=" + str(self.vlr) + ")"
        return f"Value(data={self.data, self.grad}, _prev={self._prev}, op={self._op}, label={self.label})"

    def __add__(self, other):
        if not isinstance(other, Value):
            other = Value(other)
        vlr = self.data + other.data
        _prev = [self, other]
        op = "+"
        toi = Value(vlr, _prev, op)

        def _backward():
            self.grad += toi.grad
            other.grad += toi.grad

        toi._backward = _backward

        return toi

    def __radd__(self, other):
        return self.__add__(other)

    def __mul__(self, other):
        if not isinstance(other, Value):
            other = Value(other)
        toi = Value(self.data * other.data, [self, other], "*")

        def _backward():
            self.grad += other.data * toi.grad
            other.grad += self.data * toi.grad

        toi._backward = _backward
        return toi

    def __rmul__(self, other):
        return self * other

    def __sub__(self, other):
        return self + other * (-1)

    def __pow__(self, k):
        toi = Value(self.data**k, [self], f"**{k}")

        def _backward():
            self.grad += k * self.data ** (k - 1)

        toi._backward = _backward
        return toi

    def tanh(self):
        e = math.exp(2 * self.data)
        t = (e - 1) / (e + 1)
        toi = Value(t, [self], "tanh")

        def _backward():
            self.grad += (1 - t**2) * toi.grad

        toi._backward = _backward
        return toi

    def backward(self):
        order = []
        seen = set()

        def visit(v):
            if v not in seen:
                seen.add(v)
                if v._prev is not None:
                    for _prev in v._prev:
                        visit(_prev)
                order.append(v)

        visit(self)
        self.grad = 1.0
        for i in reversed(order):
            i._backward()

        # if not self._prev:
        #     return
        # self._backward()
        # for _prev in self._prev:
        #     _prev.backward()


def show(v, depth=0):
    print(f"{'  ' * depth}{v.label}={v.data} {v._op} grad={v.grad}")
    if v._prev:
        for _prev in v._prev:
            show(_prev, depth + 1)


# a = Value(2, label="a")
# b = Value(-3, label="b")
# c = Value(10, label="c")
# e = a * b
# e.label = "e"
# d = e + c
# d.label = "d"
# f = Value(-2, label="f")
# L = d * f
# L.label = "L"
# print(L)
# L.backward()
# d._backward()
# e._backward()
# f.grad = d.vlr * L.grad
# d.grad = f.vlr * L.grad
# e.grad = d.grad
# c.grad = d.grad
# a.grad = b.vlr * e.grad
# b.grad = a.vlr * e.grad
# show(L)
# a.vlr += 0.001 * a.grad
# b.vlr += 0.001 * b.grad
# c.vlr += 0.001 * c.grad
# f.vlr += 0.001 * f.grad
# e = a * b
# d = e + c
# L = d * f
# print(L)
# show(L)

# x1 = Value(2.0, label="x1")
# x2 = Value(0.0, label="x2")
# w1 = Value(-3.0, label="w1")
# w2 = Value(1.0, label="w2")
# b = Value(6.8813735877195432, label="b")
# h = x1 * w1 + x2 * w2 + b
# h.label = "h"
# o = h.tanh()
# o.label = "o"
# o.backward()
# show(o)
