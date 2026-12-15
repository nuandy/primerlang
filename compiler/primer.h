/* For C code that a Primer program calls (the reference: Calling C): what the types of Primer are in C.
 *
 *   Integer                int64_t
 *   Int8, Int16, Int32     int8_t, int16_t, int32_t
 *   UInt16, UInt32, Byte   uint16_t, uint32_t, uint8_t
 *   Float                  double
 *   Boolean                bool
 *   Text                   const char *, which ends with a zero byte. The text belongs to whoever made it:
 *                          a C function copies what it wants to keep of a text it is given, and keeps
 *                          a text it returns, of which Primer makes a copy.
 *   Bytes, when given      two parameters: const uint8_t * and the count as int64_t. They belong to Primer.
 *   Bytes, when returned   struct primer_bytes, by value. The bytes are made with malloc, and Primer frees
 *                          them after it has copied them.
 */
#ifndef PRIMER_H
#define PRIMER_H
#include <stdbool.h>
#include <stdint.h>

struct primer_bytes { uint8_t *data; int64_t length; };

#endif
