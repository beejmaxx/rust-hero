# Smart Pointers

<div class="chapter-meta"><span>Important</span><span>Heap · shared ownership · locking</span><span>Planned</span></div>

This chapter will build from `Box<T>` to `Arc<T>` to `Arc<Mutex<T>>`, treating
each layer as the answer to a distinct requirement rather than a memorized
concurrency recipe.
