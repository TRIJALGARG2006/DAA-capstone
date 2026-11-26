# Mini-Courier Planner: Intelligent Logistics & Route Optimizer

**Course:** Design & Analysis of Algorithms (ETCCDA302)  
**Program:** B.Tech Computer Science and Engineering (Semester III)  
**Institution:** K.R. Mangalam University, Gurugram  
**Author:** Trijal Garg (Roll No: 2501010072)  
**Faculty Guide:** Dr. Shweta Agarwal  

---

## 1. Project Overview

The **Mini-Courier Planner** is an integrated algorithmic logistics prototype designed to solve real-world package dispatch and vehicle routing challenges. Given a warehouse hub with waiting parcels of varying weights, priorities, and deadlines, along with an urban road network, the planner synthesizes four classical algorithm paradigms:

1. **Phase 2A (Divide & Conquer):** Stable **Merge Sort** prioritizes packages primarily by earliest deadline (ascending) and secondarily by profit-to-weight density (descending) in $\Theta(N \log N)$ time.
2. **Phase 2B (Dynamic Programming):** Discrete **0/1 Knapsack** determines the global optimal subset of parcels maximizing total priority within the van's payload capacity $W$ in $O(N \cdot W)$ time. A **1D Space-Optimized** variant reduces memory from $O(N \cdot W)$ down to $O(W)$, achieving a **$2.58\times$ CPU cache speedup**.
3. **Phase 3A (Greedy Shortest Path):** **Dijkstra's Algorithm** with a Min-Heap Priority Queue calculates exact shortest road distances across sparse adjacency lists in $O((V + E) \log V)$ time.
4. **Phase 3B (Metric TSP Approximation):** The **Nearest-Neighbor Heuristic** coupled with **2-Opt Local Search Refinement** builds an ordered, turn-by-turn Hamiltonian delivery cycle in polynomial time $O(K \cdot (V+E)\log V + K^2)$, eliminating crossing paths.
5. **Physical Transit Model:** Converts cumulative road kilometers into arrival times at $30\text{ km/h}$, calculating exact **Safety Margins** against delivery deadlines.

The complete academic capstone report is available in **[REPORT.md](REPORT.md)** and **`REPORT.docx`**.

---

## 2. Algorithmic Architecture

| Phase | Paradigm | Algorithm | Data Structure | Time Complexity | Space Complexity |
|---|---|---|---|---|---|
| **Phase 2A** | Divide & Conquer | Stable Merge Sort | Contiguous List | $\Theta(N \log N)$ | $O(N)$ |
| **Phase 2B** | Dynamic Programming | 0/1 Knapsack (2D & 1D) | State Matrix / Array | $O(N \cdot W)$ | $O(N \cdot W)$ / $O(W)$ |
| **Phase 3A** | Greedy Graph Search | Dijkstra with Min-Heap | Adjacency List & Heap | $O((V + E) \log V)$ | $O(V)$ |
| **Phase 3B** | Heuristic Approximation | Nearest-Neighbor + 2-Opt | Sets, Parent Trees | $O(K(V+E)\log V + K^2)$ | $O(K \cdot V)$ |

---

## 3. Demonstration Walkthrough (Gurugram Benchmark)

Running the built-in 7-node Gurugram network with a $15\text{ kg}$ van capacity:

- **Input Parcels:** 7 waiting parcels (P01 to P07).
- **Merge Sort Order:** `P06 -> P03 -> P04 -> P02 -> P01 -> P05 -> P07`
- **Optimal Packing Plan:** Selected **P06, P03, P04, P01** (Total Weight: **14 kg / 15 kg**, Score: **150**). Deferred backlog: P02, P05, P07.
  - *Why was P02 (value 60, weight 7kg) dropped?* Because combining P04 (50, 5kg) and P01 (40, 4kg) yields a value of 90 for 9kg, beating P02 by $+30$ points while remaining under 15kg.
- **Shortest Delivery Tour:** `Central_Hub(0) -> Sector_14(1) -> Cyber_City(2) -> MG_Road(3) -> Golf_Course(4) -> Central_Hub(0)`
- **Route Distance:** **26.00 km** (verified 2-Opt optimal; 0.0% error vs brute-force optimum).
- **Deadline Compliance:** 100% on time (Safety margins: Sector 14: $+37\text{m}$, Cyber City: $+72\text{m}$, MG Road: $+22\text{m}$, Golf Course: $+29\text{m}$).

---

## 4. How to Run

### Standard Demo with Empirical Benchmarks
```bash
python mini_courier_planner.py
```

### Demonstration Only (Fast Execution)
```bash
python mini_courier_planner.py --no-benchmark
```

### Unseen Dataset Ingestion (City2 Delhi NCR, Capacity 20 kg)
```bash
python mini_courier_planner.py --parcels data/city2_parcels.csv --roads data/city2_roads.csv --locations data/city2_locations.csv --capacity 20 --no-benchmark
```

### Run 14 Automated Unit Tests
```bash
python -m unittest discover -s tests -v
```

### Run TSP Approximation Quality Evaluator
```bash
python tools/nn_vs_optimal.py
```

---

## 5. Project Directory Structure

```
DAA_Capstone/
├── mini_courier_planner.py     # Core integrated pipeline: Merge Sort, Knapsack, Dijkstra, NN-TSP, 2-Opt
├── requirements.txt            # Optional dependencies (matplotlib)
├── README.md                   # Operational guide & architecture overview (this file)
├── REPORT.md                   # Full academic capstone report
├── REPORT.docx                 # Microsoft Word submission document
├── data/                       # CSV datasets (built-in sample and unseen city2 networks)
├── tests/test_planner.py       # 14 unit tests comparing against brute-force/Floyd-Warshall oracles
├── tools/                      # Validation tools (nn_vs_optimal.py, render_screenshots.py, etc.)
├── results/                    # Benchmark CSV, runtime chart, and execution traces
├── screenshots/                # Terminal output evidence images
└── docs/design_flow.png        # System pipeline architecture flowchart
```
