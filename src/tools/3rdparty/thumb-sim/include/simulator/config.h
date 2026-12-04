/*
 * MIT License
 *
 * Copyright (c) 2018 Andres Amaya Garcia
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to
 * deal in the Software without restriction, including without limitation the
 * rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
 * sell copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
 * FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
 * IN THE SOFTWARE.
 */
#ifndef _CONFIG_H_
#define _CONFIG_H_

#include <cstdint>

#if !defined(MEM_SIZE_WORDS)
/* Set the memory size large enough (256KB) to avoid any problems */
#define MEM_SIZE_WORDS 0x40000
#endif /* MEM_SIZE_WORDS */

#if !defined(MEM_ACCESS_WIDTH_WORDS)
#define MEM_ACCESS_WIDTH_WORDS 1
#endif /* MEM_ACCESS_WIDTH_WORDS */

#if !defined(MEM_PIPELINE_SIZE)
#define MEM_PIPELINE_SIZE 2
#endif /* MEM_PIPELINE_SIZE */

#endif /* _CONFIG_H_ */
