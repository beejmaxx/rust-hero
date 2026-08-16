# Integration

This program sends owned jobs to worker threads and returns typed results. It
combines structs, enums, iterators, channels, `Arc`, `Mutex`, and `Result`
without hiding the ownership transitions.

## Types

```rust,ignore
#[derive(Debug)]
struct Job { id: usize, values: Vec<u64> }

#[derive(Debug)]
enum JobError { Empty }

type JobResult = Result<u64, JobError>;
type Completed = (usize, JobResult);
```

```text
Job          owned work sent to a worker
JobResult    success total or typed failure
Completed    job ID paired with its result
```

The aliases shorten repeated wrapper types; they do not create new types.

## Operation

Evaluation consumes a job because it owns and processes the job's vector:

```rust
#[derive(Debug)]
struct Job { values: Vec<u64> }

#[derive(Debug)]
enum JobError { Empty }

fn evaluate(job: Job) -> Result<u64, JobError> {
    if job.values.is_empty() {
        return Err(JobError::Empty);
    }
    Ok(job.values.into_iter().sum())
}

fn main() {
    let result = evaluate(Job { values: vec![10, 20, 30] });
    println!("{result:?}");
}
```

`into_iter` moves each value from the vector. Consuming the elements matches
the function's ownership contract.

## Worker

The standard channel receiver is single-consumer. Wrap it in
`Arc<Mutex<_>>` so several workers can take turns receiving jobs:

```rust,ignore
fn worker(
    jobs: Arc<Mutex<mpsc::Receiver<Job>>>,
    results: mpsc::Sender<Completed>,
) {
    loop {
        let received = jobs.lock().unwrap().recv();
        let Ok(job) = received else { break };

        let id = job.id;
        let result = evaluate(job);

        if results.send((id, result)).is_err() {
            break;
        }
    }
}
```

Trace one iteration:

```text
jobs                         Arc<Mutex<Receiver<Job>>>
jobs.lock()                  Result<MutexGuard<Receiver<Job>>, _>
.unwrap()                    MutexGuard<Receiver<Job>>
.recv()                      Result<Job, RecvError>
job                          Job
evaluate(job)                Result<u64, JobError>
(id, result)                 (usize, Result<u64, JobError>)
results.send(...)            Result<(), SendError<Completed>>
```

Each method removes or adds one wrapper. Do not jump directly from the mutex to
the job.

## Program

The complete program makes channel types explicit at their creation points:

```rust
use std::sync::{mpsc, Arc, Mutex};
use std::thread;

#[derive(Debug)]
struct Job { id: usize, values: Vec<u64> }

#[derive(Debug)]
enum JobError { Empty }

type JobResult = Result<u64, JobError>;
type Completed = (usize, JobResult);

fn evaluate(job: Job) -> JobResult {
    if job.values.is_empty() {
        return Err(JobError::Empty);
    }
    Ok(job.values.into_iter().sum())
}

fn worker(
    jobs: Arc<Mutex<mpsc::Receiver<Job>>>,
    results: mpsc::Sender<Completed>,
) {
    loop {
        let received = jobs.lock().unwrap().recv();
        let Ok(job) = received else { break };

        let id = job.id;
        let result = evaluate(job);
        if results.send((id, result)).is_err() { break; }
    }
}

fn main() {
    let (job_sender, job_receiver) = mpsc::channel::<Job>();
    let (result_sender, result_receiver) = mpsc::channel::<Completed>();
    let job_receiver = Arc::new(Mutex::new(job_receiver));
    let mut workers = Vec::new();

    for _ in 0..2 {
        let jobs = Arc::clone(&job_receiver);
        let results = result_sender.clone();
        workers.push(thread::spawn(move || worker(jobs, results)));
    }
    drop(result_sender);

    let jobs = [
        Job { id: 1, values: vec![10, 20, 30] },
        Job { id: 2, values: vec![] },
        Job { id: 3, values: vec![7, 8] },
    ];

    for job in jobs { job_sender.send(job).unwrap(); }
    drop(job_sender);

    for (id, result) in result_receiver {
        println!("job {id}: {result:?}");
    }
    for worker in workers { worker.join().unwrap(); }
}
```

Result order is nondeterministic because workers finish independently.

## Ownership

```text
main creates Job
    ↓ send(job) moves it
job channel owns Job
    ↓ recv() transfers it
worker owns Job
    ↓ evaluate(job) consumes it
worker owns JobResult
    ↓ send((id, result)) moves it
result channel owns Completed
    ↓ iteration transfers it
main owns Completed
```

`Arc::clone` creates another owner of the receiver wrapper. It does not clone
the receiver or queued jobs. `Mutex::lock` temporarily borrows access to that
single receiver.

## Capture

```rust,ignore
thread::spawn(move || worker(jobs, results))
```

separates into:

```text
move closure       moves jobs and results into the closure
worker call        moves both closure-owned values into worker
worker body        borrows jobs for lock and results for send
```

Moving a value into one scope does not prevent borrowing it within that scope.

## Shutdown

Channel disconnection supplies the shutdown protocol:

1. main drops `job_sender` after submitting work;
2. workers observe `RecvError` after the queue becomes empty;
3. workers drop their result senders when they return;
4. main's result loop ends after every result sender is gone; and
5. main joins every worker.

Leaving an unused sender alive would keep the receiver waiting. Ownership of
channel endpoints therefore controls termination.

## Alternatives

The receiver mutex serializes only job acquisition, not evaluation. Other
designs may give each worker a channel, use a multi-consumer channel, borrow
input with scoped threads, use Rayon for in-memory data, or use Tokio channels
for asynchronous producers and consumers.

Choose from the required ownership and scheduling behavior, then trace the
concrete wrapper types at every boundary.
