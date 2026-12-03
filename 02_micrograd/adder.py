import math

root = math.sqrt
print(root(36))


def make_adder(k):
    def add(x):
        return x + k

    return add


add_2 = make_adder(2)
print(add_2(10))
