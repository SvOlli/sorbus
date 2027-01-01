
Core Messaging
==============

(TODO before release: clean up here)

The Sorbus Computer with it's JAM core is intended to be an
implementation that a single person can understand with all it's
facettes.

However, the way the two micro controller cores in the RP2040 of the
mainboard communicate with each other has become a little complex. This
is due to a couple of reasons. One is performance: the communication has
to be efficient to provide a 6502 clock speed of more than 1MHz. Another
one is stabiliy of the clock. But to achive these goals, there have been
a couple of changes and rewrites of the code. To allow for an easier
entry into this code, this page was created.

This diagram looks like this:

![cores_communication](../images/jam_cores_communication.png)

Now, let's take a look at all the components shown here.

Memory
------

This part is an inside view of the core-to-core communication between the
`bus-core` and `io-core`.

Main source of communication is the memory. The internal I/O area is first
of all treated like normal memory. When it's written to, the data is kept
in the "I/O RAM". But even more, the data read from I/O space is read from
"I/O RAM". This mean that the I/O data needs to be prepared in advance.

Also, when an address is shared in a way that read and write have totally
different functions, then the write handler must ensure that the written
data will be replaced with the one required by the next read.

The Multicore Fifo
------------------

The `bus-core` send messages to the `io-core` on what needs further
attention. The message is packed into an `uint32`. This is unidirectional
and "fire and forget". The data sent is just the bus state. With one
exception: if bit 31 is set, a FIFO overflow was detected and the
`bus-core` waited for the `io-core` to process the messages.

User Input
----------

Things would be so much easier without the user input. However, the
`io-core` besides checking for messages from the multicore fifo also
needs to check for user input via and output by the program do be sent
over the USB UART.

The I/O core does each of these things with different priorities:

- handle mass storage
- handle user input from UART
- handle program output to UART
- handle FIFO messages

For storing the data for input and output the queues were implemented
to be as quick as possible.

The CPU pins
------------

| Signal | 65C02 | bus-core | io-core | comment |
| ------ | ----- | -------- | ------- | ------- |
| A0-A15 |   o   |    i     |         |         |
| D0-D7  |   x   |    x     |         |         |
| R/!W   |   o   |    i     |         |         |
| CLK    |   i   |    o     |         |         |
| RDY    |   i   |    x     |    o    | bus-core pulls RDY=0 on TRAP |
| IRQ    |   i   |          |    o    | likely to be also triggered by expansion card |
| NMI    |   i   |          |    o    | likely to be also triggered by expansion card |
| RESET  |   i   |          |    x    |         |

- x: used for input and output
- i: input only
- o: output only


The Bus Loop
------------

This is a simplified flowchart of the code running on core 1 driving the bus.
The focus is on being timing exact, where timing exact means that whatever
branches are taken, the time spent in a loop is always the same, measured in
RP2040 clock cycles. Simplified means that a few simple branches just skipping
a single instruction are hidden inside code blocks and the error handling of a
FIFO overflow is not shown here, even though it is implemented.

Hints for easier understanding the chart:

- green arrows indicate a branch not taken (fall through)
- red arrows indicate a branch taken using extra clock cycle
- black arrows indicate normal program flow (fall through)
- `@` indicates the current clock cycle (for both high and low CLK)
- `+` indicates the number of clock cycles added by execution

![bus_loop](../images/bus_loop_flowchart.png)
