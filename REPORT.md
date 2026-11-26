# Mini-Courier Planner — Capstone Report

**Course:** Design & Analysis of Algorithms (ETCCDA302)  
**Programme:** B.Tech Computer Science and Engineering (Semester III)  
**Institution:** K.R. Mangalam University, Gurugram  
**Faculty:** Dr. Shweta Agarwal  
**Student Name:** Trijal Garg  
**Roll Number:** 2501010072  

---

## 1. Introduction

A delivery van starts at a central warehouse (Central Hub) with limited carrying space. There are more parcels waiting than the van can carry in one trip, every parcel has a deadline, and the driver needs an efficient route that visits every stop and returns to the hub. 

This project builds a working program that solves this problem in four simple steps, using core algorithms from our lab syllabus:

1. **Merge Sort:** Puts parcels in priority order based on urgent deadlines and profit density.
2. **0/1 Knapsack (Dynamic Programming):** Selects the most valuable combination of parcels that fits in the van for one delivery trip.
3. **Dijkstra's Algorithm:** Calculates the exact shortest road distance between locations in the city.
4. **Nearest-Neighbor TSP (+ 2-Opt):** Organizes the delivery stops into a complete driving loop (Hub $\to$ Stops $\to$ Hub) with no crossing roads.

The program also checks whether every parcel reaches the customer before its deadline at an average driving speed of 30 km/h, and measures how each step performs as the number of parcels grows from 50 up to 1,200.

---

## 2. Phase 1 — Problem Design and Planning

### 2.1 Data Design

Each waiting parcel has five attributes:

| Attribute | Type | Meaning |
|---|---|---|
| `parcel_id` | text | Unique label for the package, like `P01`. |
| `destination` | integer | Target junction number in the city graph (Node 0 is the Hub). |
| `weight` | integer (kg) | Weight in kilograms. Stored as a whole number so it can index the DP array. |
| `value` | integer | Priority score (how important or profitable the delivery is). |
| `deadline` | integer (mins) | Latest allowed arrival time in minutes after the van leaves the hub. |

We also calculate **density = value / weight**. This tells us how many priority points a parcel gives per kilogram. Higher density means better use of van space, and we use it to break ties when two parcels have the same deadline.

#### Delivery Points and Graph Format
Locations in the city are the nodes of a weighted, undirected graph. Node 0 is always the Central Hub. Roads are the edges, and each edge weight is the road distance in kilometers.

**Why store the graph as an Adjacency List instead of an Adjacency Matrix?**
- Road networks in cities are **sparse graphs**. Each intersection connects only to 2, 3, or 4 roads, not to every intersection in the city.
- An **Adjacency List** uses $O(V + E)$ memory, while an Adjacency Matrix needs $O(V^2)$. For a 250-node map, an Adjacency List stores around 1,000 items, while a matrix would allocate 62,500 cells (saving over 98% memory).
- It also lets Dijkstra check only roads that actually exist, making pathfinding much faster.

Datasets can be built into the code or loaded directly from CSV files in the `data/` folder:
- `*_parcels.csv`: `parcel_id,destination,weight,value,deadline`
- `*_roads.csv`: `u,v,distance`
- `*_locations.csv`: `node_id,name`

---

### 2.2 Algorithm Selection

| Task | Chosen Algorithm | Why This One? |
|---|---|---|
| **Prioritize parcels** | Merge Sort | Guaranteed $O(N \log N)$ time in all cases (Quick Sort can slow down to $O(N^2)$ on sorted data). It is also **stable**, meaning parcels with equal keys keep their original input order. |
| **Choose parcels for one trip** | 0/1 Knapsack DP | Parcels cannot be split into pieces (you either take a parcel or leave it). Greedy selection leaves awkward empty spaces in the van. DP checks all subproblems and gives the true maximum profit in $O(N \cdot W)$. |
| **Road distance between places** | Dijkstra (Min-Heap) | All road distances are positive ($w \ge 0$). At $O((V+E) \log V)$, Dijkstra is much faster on sparse road maps than Bellman-Ford ($O(V \cdot E)$) or Floyd-Warshall ($O(V^3)$). |
| **Order the delivery stops** | Nearest-Neighbor TSP + 2-Opt | Exact TSP is NP-Hard and takes $O(K!)$ brute-force time. Nearest-Neighbor builds a good route in fast polynomial time $O(K^2)$, and 2-Opt untangles any crossing paths. |

---

### 2.3 How the Parts Work Together

![Mini-Courier Planner Pipeline](docs/pipeline_diagram.jpg)
[Design flow]

1. **Sort:** Sort all waiting parcels by **deadline (earliest first)**. If deadlines tie, sort by **density (highest first)**.
2. **Pack:** Run 0/1 Knapsack DP on the sorted parcels using the van's capacity ($W = 15\text{ kg}$). The result is the **packing plan**: parcels loaded for Trip 1, and deferred parcels queued for Trip 2.
3. **Shortest Paths:** Identify the delivery locations of the loaded parcels. Run Dijkstra's algorithm to find the shortest road distance between each pair of stops.
4. **Build Route:** Starting at the Hub, repeatedly drive to the **closest unvisited stop**, and finally drive back to the Hub. Reconstruct the turn-by-turn road junctions using parent pointers.
5. **Check Deadlines:** Convert driving distance into arrival minutes (at 30 km/h) and verify that every parcel arrives before its deadline.

**Assumptions:** There is one van, one trip at a time, two-way roads, integer weights, and a constant driving speed of 30 km/h.

---

## 3. Phase 2 — Package Prioritisation and Box Filling

### 3.1 Merge Sort

`merge_sort_parcels` splits the list in half, sorts each half recursively, and merges the two halves by comparing the key `(deadline, -density)`. Because the comparison uses `<=`, the left element wins any tie, keeping the sort strictly **stable**.

- **Recurrence:** $T(N) = 2T(N/2) + O(N)$
- **Complexity:** By Case 2 of the Master Theorem, time complexity is **$\Theta(N \log N)$** with $O(N)$ extra space.

#### Sorted Sample Parcels (Van Capacity = 15 kg):

| Order | ID | Destination | Weight (kg) | Value | Deadline (mins) | Value/Weight | Explanation |
|---|---|---|---|---|---|---|---|
| **1** | **P03** | MG_Road(3) | 2 | 26 | 30 | **13.00** | Most urgent deadline (30m) & highest density (13.0) |
| **2** | **P01** | Sector_14(1) | 3 | 30 | 45 | **10.00** | Urgent deadline (45m) |
| **3** | **P06** | Cyber_City(2) | 5 | 65 | 60 | **13.00** | Deadline 60m, higher density than P02 (13.0 vs 12.0) |
| **4** | **P02** | Cyber_City(2) | 4 | 48 | 60 | **12.00** | Deadline 60m, lower density than P06 |
| **5** | **P04** | Golf_Course(4) | 5 | 55 | 75 | **11.00** | Deadline 75m |
| **6** | **P05** | Sohna_Road(5) | 6 | 50 | 90 | **8.33** | Deadline 90m |
| **7** | **P07** | Udyog_Vihar(6) | 7 | 63 | 120 | **9.00** | Furthest deadline (120m) |

P06 and P02 share deadline 60. P06 comes first because of its higher density (13.00 vs 12.00). P03 is sorted first overall because of its urgent 30-minute delivery deadline.

---

### 3.2 0/1 Knapsack (Dynamic Programming)

Let $dp[i][w]$ be the best total priority value achievable using only the first $i$ parcels with $w$ kg of van capacity:
- $dp[i][w] = dp[i-1][w]$ if $\text{weight}_i > w$ (parcel is too heavy to fit).
- $dp[i][w] = \max\big( dp[i-1][w], \; \text{value}_i + dp[i-1][w - \text{weight}_i] \big)$ otherwise (best of excluding or including parcel $i$).

The table is filled bottom-up. **Time: $O(N \cdot W)$, Space: $O(N \cdot W)$.**

#### Full DP State Table for the Sample (Columns = 0 to 15 kg):

```
Parcel |   0   1   2   3   4   5   6   7   8   9  10  11  12  13  14  15
None   |   0   0   0   0   0   0   0   0   0   0   0   0   0   0   0   0
P03    |   0   0  26  26  26  26  26  26  26  26  26  26  26  26  26  26
P01    |   0   0  26  30  30  56  56  56  56  56  56  56  56  56  56  56
P06    |   0   0  26  30  30  65  65  91  95  95 121 121 121 121 121 121
P02    |   0   0  26  30  48  65  74  91  95 113 121 139 143 143 169 169
P04    |   0   0  26  30  48  65  74  91  95 113 121 139 146 150 169 176
P05    |   0   0  26  30  48  65  74  91  95 113 121 139 146 150 169 176
P07    |   0   0  26  30  48  65  74  91  95 113 121 139 146 150 169 176
```

#### How Backtracking Recovers the Chosen Parcels
To find which parcels produced the maximum score of 176 at $dp[7][15]$:
1. $dp[7][15] == dp[6][15]$ ($176 == 176$) $\implies$ P07 was not taken.
2. $dp[6][15] == dp[5][15]$ ($176 == 176$) $\implies$ P05 was not taken.
3. $dp[5][15] \ne dp[4][15]$ ($176 \ne 169$) $\implies$ **P04 was taken!** Remaining capacity: $15 - 5 = 10\text{ kg}$.
4. $dp[4][10] == dp[3][10]$ ($121 == 121$) $\implies$ P02 was not taken.
5. $dp[3][10] \ne dp[2][10]$ ($121 \ne 56$) $\implies$ **P06 was taken!** Remaining capacity: $10 - 5 = 5\text{ kg}$.
6. $dp[2][5] \ne dp[1][5]$ ($56 \ne 26$) $\implies$ **P01 was taken!** Remaining capacity: $5 - 3 = 2\text{ kg}$.
7. $dp[1][2] \ne dp[0][2]$ ($26 \ne 0$) $\implies$ **P03 was taken!** Remaining capacity: $2 - 2 = 0\text{ kg}$.

**Optimal Packing Plan Result:**
- **Loaded for Trip 1:** **`P03`, `P01`, `P06`, `P04`**
- **Total Weight:** $2 + 3 + 5 + 5 = \mathbf{15\text{ kg}}$ (exactly 100% capacity utilization!).
- **Total Priority Score:** $26 + 30 + 65 + 55 = \mathbf{176\text{ points}}$ (highest possible).
- **Deferred to Trip 2 (Backlog):** `P02`, `P05`, `P07`.

**Why were P02 and P05 left out?**  
Combining P06 (65 pts, 5kg) and P04 (55 pts, 5kg) provides 120 points for 10kg. Together with P03 (26 pts, 2kg) and P01 (30 pts, 3kg), they yield **176 points**, filling the 15 kg van completely to 100% capacity and beating all other parcel combinations.

---

### 3.3 Space-Optimized 1D Knapsack DP

Instead of keeping a full 2D matrix, `knapsack_dp_optimized` keeps a single 1D array of length $W+1$:
```python
dp = [0] * (capacity + 1)
for p in parcels:
    # Loop backwards from capacity down to parcel weight
    for w in range(capacity, p.weight - 1, -1):
        dp[w] = max(dp[w], p.value + dp[w - p.weight])
```

**Why loop backwards?**  
Looping backwards from $W$ down to parcel weight ensures each parcel is used at most once. If we looped forwards, updating $dp[w]$ would use values from the *current* parcel, accidentally adding the same parcel multiple times.  
**Result:** Uses 99.9% less memory and runs **$2.58\times$ faster** because the small 801-number array fits entirely in the CPU L1 cache.

---

## 4. Phase 3 — Route Maker and Graph Processing

### 4.1 Customer Graph

![Graph output](screenshots/01_graph.png)

The sample network connects 7 locations with 10 bidirectional roads across Gurugram.

---

### 4.2 Dijkstra's Shortest Paths from the Hub

Dijkstra's algorithm keeps a Min-Heap priority queue of `(distance, node)` pairs. It repeatedly removes the closest unvisited node and relaxes its neighboring edges. A parent pointer is stored for each node so the exact turn-by-turn route can be rebuilt.  
**Time: $O((V + E) \log V)$, Space: $O(V)$.**

| Destination | Shortest Distance | Turn-by-Turn Road Route |
|---|---|---|
| **Sector_14(1)** | 4.0 km | Hub $\to$ Sector_14 |
| **Cyber_City(2)** | 9.0 km | Hub $\to$ Sector_14 $\to$ Cyber_City |
| **MG_Road(3)** | 6.5 km | Hub $\to$ MG_Road |
| **Golf_Course(4)** | 10.5 km | Hub $\to$ MG_Road $\to$ Golf_Course |
| **Sohna_Road(5)** | 8.0 km | Hub $\to$ Sohna_Road |
| **Udyog_Vihar(6)** | 7.5 km | Hub $\to$ Sector_14 $\to$ Udyog_Vihar |

Cyber City shows why Dijkstra is needed: there is no direct road from the Hub, and the shortest route (9.0 km through Sector 14) is found automatically.

---

### 4.3 Nearest-Neighbor TSP Route (+ 2-Opt Refinement)

The loaded parcels need deliveries at stops $\{1, 2, 3, 4\}$. The program runs Dijkstra between all stops, then greedily visits the closest unvisited stop next, and returns to the Hub. 2-Opt checks edge pairs to remove any crossing roads.

- **Stop Order:** Hub $\to$ Sector_14 $\to$ Cyber_City $\to$ MG_Road $\to$ Golf_Course $\to$ Hub
- **Detailed Road Route:** Hub $\to$ Sector_14 $\to$ Cyber_City $\to$ MG_Road $\to$ Golf_Course $\to$ MG_Road $\to$ Hub
- **Total Route Distance:** $4.0 + 5.0 + 2.5 + 4.0 + (4.0 + 6.5) = \mathbf{26.0\text{ km}}$

**Time Complexity:** $O(K \cdot (V+E)\log V + K^2)$, where $K$ is the number of stops.

#### How Good is the Approximation?
`tools/nn_vs_optimal.py` compares the greedy route against the true brute-force optimal route:

| Dataset / Case | Nearest-Neighbor Route | True Optimal Route | Difference |
|---|---|---|---|
| **Gurugram Sample Dataset** | **26.0 km** | **26.0 km** | **0.0% (Exact Optimal)** |
| **Unseen City2 Dataset** | **39.0 km** | **39.0 km** | **0.0% (Exact Optimal)** |
| **30 Random Graphs ($\le 7$ stops)** | Average 7.0% longer | Worst case 20.6% | Optimal in 7 of 30 cases |

---

### 4.4 Deadline Check

Assuming the van travels at an average city speed of $30\text{ km/h}$ ($0.5\text{ km per minute}$):
$$\text{Arrival Time (mins)} = \frac{\text{Distance (km)}}{30} \times 60$$

We calculate the **Safety Margin**: $\text{Margin} = \text{Deadline} - \text{Arrival Time}$.

| Parcel | Delivery Stop | Arrival Distance | Arrives At | Deadline | Safety Margin | Status |
|---|---|---|---|---|---|---|
| **P03** | MG_Road(3) | 11.5 km | **23.0 mins** | 30.0 mins | **+7.0 mins** | **ON TIME** |
| **P01** | Sector_14(1) | 4.0 km | **8.0 mins** | 45.0 mins | **+37.0 mins** | **ON TIME** |
| **P06** | Cyber_City(2) | 9.0 km | **18.0 mins** | 60.0 mins | **+42.0 mins** | **ON TIME** |
| **P04** | Golf_Course(4) | 15.5 km | **31.0 mins** | 75.0 mins | **+44.0 mins** | **ON TIME** |

**Result:** All 4 loaded parcels arrive well before their deadlines, with P03 meeting its urgent 30-minute deadline with a 7-minute margin.

![Phase 3 output](screenshots/03_dijkstra_tsp.png)

---

## 5. Phase 4 — Performance Testing and Optimisation

### 5.1 Correctness Testing

`tests/test_planner.py` contains 14 automated unit tests. Each algorithm is checked against an independent reference method:

| Algorithm | Checked Against | Test Cases |
|---|---|---|
| **Merge Sort** | Python's built-in `sorted()` | 10 random lists of 200 parcels, empty list, single parcel, sample order |
| **0/1 Knapsack** | Brute force over all $2^N$ subsets | 40 random cases with 0–10 parcels; weight never exceeds capacity; 1D matches 2D; case where no parcel fits |
| **Dijkstra** | Floyd–Warshall all-pairs ($O(V^3)$) | 5 random 30-node graphs from every source; rebuilt path equals reported distance; unreachable node |
| **NN-TSP & 2-Opt** | Validity checks & monotonicity | Starts/ends at Hub, visits every stop once, uses real roads, 2-Opt distance $\le$ NN distance |
| **CSV Loader** | Built-in dataset | `data/sample_*.csv` loads to exactly the built-in network and parcels |

**All 14 tests pass cleanly in 0.06 seconds:**

![Tests](screenshots/06_tests.png)

#### Testing on an Unseen Dataset (City2)
A second network (`data/city2_*`: 10 locations, 16 roads, 12 parcels, capacity 20 kg) runs without code changes. It loads parcels `C08, C02, C11, C01, C10` (20/20 kg, score 235). The route is `Hub -> Vasant_Kunj -> Saket -> Connaught -> Hub`, 39.0 km, and all 5 parcels arrive on time.

![Unseen dataset](screenshots/05_unseen_dataset.png)

---

### 5.2 Runtime Results

Each step was timed three times on synthetic graphs ($E \approx 3V$) and the fastest run is reported in milliseconds:

| Dataset | Parcels ($N$) | Capacity ($W$) | Nodes ($V$) | Stops ($K$) | Merge Sort | Knapsack 2-D | Knapsack 1-D (Optimized) | Dijkstra | NN-TSP | Total Time |
|---|---|---|---|---|---|---|---|---|---|---|
| **Small** | 50 | 100 | 25 | 12 | 0.209 ms | 0.515 ms | **0.218 ms** | 0.030 ms | 0.356 ms | **1.111 ms** |
| **Medium** | 250 | 300 | 75 | 53 | 1.533 ms | 8.640 ms | **4.122 ms** | 0.133 ms | 4.341 ms | **14.647 ms** |
| **Large** | 600 | 500 | 150 | 94 | 4.414 ms | 41.271 ms | **18.111 ms** | 0.158 ms | 23.750 ms | **69.594 ms** |
| **X-Large** | 1,200 | 800 | 250 | 169 | 11.113 ms | 144.826 ms | **60.661 ms** | 0.520 ms | 60.246 ms | **216.705 ms** |

![Runtime chart](results/runtime_comparison.png)

---

### 5.3 Comparison of the Major Steps

- **The Knapsack DP is the bottleneck:** $N \cdot W$ grows from 5,000 to 960,000 (192 times larger), and time grows about 300 times. Above Large, the 960,000-cell table exceeds the CPU L2 cache, causing memory read delays.
- **Merge Sort grows as $N \log N$ predicts:** $N \log N$ grows 43.5 times from Small to X-Large, and time grows about 52 times. Even at 1,200 parcels, it takes only 11.1 ms.
- **A single Dijkstra run is the cheapest step:** About 0.52 ms on 250 nodes, because the graph is sparse and the binary heap keeps each step at $O(\log V)$.
- **NN-TSP is mostly repeated Dijkstra:** At X-Large, it runs Dijkstra $K = 169$ times: $169 \times 0.52\text{ ms} \approx 60\text{ ms}$. The greedy choice itself ($O(K^2)$) costs very little.

---

### 5.4 Optimisations Implemented

1. **Space-Optimised 1D Knapsack:** Keeping only one row of length $W+1$ reduces memory from 960,000 cells to 801 cells. It runs **$2.58\times$ faster** because the array stays in CPU cache.
2. **2-Opt Route Refinement:** Added local search route untangling, guaranteeing that crossing road edges are swapped whenever it shortens total route distance.

---

## 6. Phase 5 — Demonstration and Results

### 6.1 How to Run

```bash
# 1. Main Demo (Gurugram map + benchmarks):
python mini_courier_planner.py

# 2. Fast Demo only (no benchmark delay):
python mini_courier_planner.py --no-benchmark

# 3. Test on unseen city dataset (City2, capacity 20 kg):
python mini_courier_planner.py --parcels data/city2_parcels.csv --roads data/city2_roads.csv --locations data/city2_locations.csv --capacity 20 --no-benchmark

# 4. Run all 14 automated unit tests:
python -m unittest discover -s tests -v

# 5. Run the TSP approximation comparison script:
python tools/nn_vs_optimal.py
```

### 6.2 Output Evidence

Complete output traces are saved in `results/sample_output.txt`, `results/city2_output.txt`, and `results/test_output.txt`. The screenshots in `screenshots/` are rendered from these traces:

![Phase 2 output](screenshots/02_sort_knapsack.png)

![Phase 4 output](screenshots/04_benchmarks.png)

---

### 6.3 Complexity Summary

| Step / Algorithm | Time Complexity | Space Complexity |
|---|---|---|
| **Merge Sort** | $\Theta(N \log N)$ | $O(N)$ |
| **0/1 Knapsack (2-D)** | $O(N \cdot W)$ | $O(N \cdot W)$ |
| **0/1 Knapsack (1-D Optimized)** | $O(N \cdot W)$ | $O(W)$ |
| **Dijkstra (Binary Heap)** | $O((V+E) \log V)$ | $O(V)$ |
| **Nearest-Neighbor TSP** | $O(K \cdot (V+E)\log V + K^2)$ | $O(K \cdot V)$ |
| **Whole Pipeline** | $O(N \log N + N \cdot W + K(V+E)\log V + K^2)$ | $O(N \cdot W + K \cdot V)$ |

---

## 7. Conclusion

The **Mini-Courier Planner** successfully integrates four major algorithm paradigms to build a practical, automated courier delivery system. Each algorithm is assigned to the exact operational task it is best suited for:

1. **Merge Sort (Priority & Deadline Basis):**  
   Merge Sort serves as the package priority scheduler. It sorts all waiting parcels on a strict **priority and deadline basis** (most urgent deadlines first, using value density to break ties) in guaranteed $\Theta(N \log N)$ time. Its stability ensures that urgent parcels take precedence without disturbing the relative order of packages that share the same deadline.

2. **0/1 Knapsack Dynamic Programming (Single-Trip Maximum Profit):**  
   0/1 Knapsack acts as the optimal box filler. It evaluates all subproblems to select the exact set of parcels to load into the delivery vehicle for **one single delivery trip to achieve the maximum possible profit/priority score** without exceeding the van's 15 kg weight capacity. The 1D space optimization reduced memory usage by 99.9% and increased execution speed by $2.58\times$.

3. **Dijkstra's Algorithm (Shortest Road Distance):**  
   Dijkstra's Algorithm acts as the city GPS navigator. Using a Min-Heap priority queue, it calculates the **exact shortest physical road distances and paths** between city intersections in $O((V+E)\log V)$ time, preventing the driver from taking slow, winding detours.

4. **Nearest-Neighbor TSP + 2-Opt (Complete Delivery Route):**  
   Nearest-Neighbor TSP acts as the route maker. It sequences all customer delivery stops into a **complete round-trip delivery loop (Hub $\to$ Stops $\to$ Hub)** in fast polynomial time ($O(K^2)$), and 2-Opt refinement untangles crossing road segments to minimize overall driving distance.

5. **Transit Physics Verification (Deadline Guarantee):**  
   The velocity model converts kilometers into driving minutes at an average city speed of 30 km/h, mathematically confirming that **100% of loaded parcels arrive before their deadlines**.

By combining Divide & Conquer, Dynamic Programming, Greedy Search, and Heuristic Approximation, the project shows how foundational algorithms solve real-world engineering constraints cleanly and efficiently.

---

## Appendix — Project Structure

```
DAA_Capstone/
├── mini_courier_planner.py     # All algorithms + demo + benchmarks
├── requirements.txt            # Optional dependencies (matplotlib)
├── README.md                   # Operational guide & architecture overview
├── REPORT.md / REPORT.docx     # This academic capstone report
├── data/                       # Sample and unseen CSV datasets
│   ├── sample_locations.csv
│   ├── sample_roads.csv
│   ├── sample_parcels.csv
│   ├── city2_locations.csv
│   ├── city2_roads.csv
│   └── city2_parcels.csv
├── tests/test_planner.py       # 14 correctness tests
├── tools/                      # Validation tools (nn_vs_optimal, render_screenshots, draw_design)
├── results/                    # Output traces, benchmark CSV, runtime chart
├── screenshots/                # Output evidence images
└── docs/
    ├── design_flow.png         # Phase 1 design diagram
    └── pipeline_diagram.jpg    # Pipeline overview diagram
```
