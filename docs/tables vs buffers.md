while not currently used, buffers offer more advantages over tables.

Tables are faster whenever indexing is inlined via `for i, v in ... do`. They are slower at indexing than buffers when directly doing `tbl[idx]`.

Buffers offer less memory usage than tables (so faster allocation and memory management), are faster at indexing, but can't be inlined, thus being slower than `for i, v in ... do`.

