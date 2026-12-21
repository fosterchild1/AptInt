2 (more to come) structures are used to represent bigintegers. these are:
- **AptInt**, the high level representation, which contains only the limbs and signum
- **IntView**, the lower level representation, which contains a limbs reference, view start/end.

**Intviews** are the preferred use for the backend, due to the insane performance hit that table.create/table.clone/table.move/etc. have. it allows for a single allocation at the start of any algorithm, compared to many calls along the steps of the algorithm. 
Although intview does introduce problems too, such as GC, they are way less time expensive.

### intviews are eventually going to be replaced by bufferviews, as indexing buffers is faster than tables.