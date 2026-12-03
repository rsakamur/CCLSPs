/*********************************************
 * CCLSP-FixOH-NS (Model 3, Scenario A)
 * Cooling Center Location and Scheduling Problem with fixed operating hours
 * and no Sunday operations
 * OPL / IBM ILOG CPLEX Optimization Studio 12.8
 *
 * Notation follows the manuscript. Hours are indexed 0..T, so T = 23 in the
 * data file corresponds to T = 24 hours per day in the manuscript.
 * Days are restricted to Monday-Saturday (D = 6 in the data file).
 * Suffix "_w" denotes walking access.
 *********************************************/
int N=...; // Number of candidate sites (indexed 1..N)
int M=...; // Number of demand points (indexed 1..M); individuals experiencing homelessness in the case study
int D=...; // Number of days in the planning period (Monday-Saturday)
int T=...; // Last hour index of a day (hours are indexed 0..T)
int R=...; // Daily operating duration (R_j)
float QW=...; // Total operating hours of the current system over the planning period
float q[0..T]=...; // Temporal heat-risk weight for hour t (q_t)
{int} c_w[1..M]; // Set of candidate sites within the coverage distance of demand point i (N_i)
float maxdist_w=...; // Coverage distance threshold (0.75 miles in the case study)

// Pairs of demand points and candidate sites with the distance between them
tuple DistPair{
	int HID; // Demand point ID
	int CID; // Candidate site ID
	float dist; // Distance between demand point and candidate site (miles)
};

DistPair L[1..M*N]=...; // All demand point-candidate site pairs

// Decision variables
dvar int xw[1..N][0..T-R+1] in 0..1; // x_jt: 1 if site j starts operating at hour t (same start time on all operating days)
dvar int yw[1..M][1..D][0..T] in 0..1; // y_idt: 1 if demand point i is covered at hour t on day d
dvar int uw[1..N][0..T] in 0..1; // u_jt: 1 if site j operates at hour t under its daily schedule
dvar int ww[1..N][1..D][0..T] in 0..1; // w_jdt: 1 if site j operates at hour t on day d

execute PreProcessing {
   // Build the coverage sets N_i from the distance threshold
   for (var i=1; i<=M*N; i++){
      if (L[i].dist<=maxdist_w) c_w[L[i].HID].add(L[i].CID);
   }
}

// Objective: maximize heat-risk-weighted coverage
maximize 
	sum(i in 1..M, d in 1..D, t in 0..T) q[t]*yw[i][d][t];

subject to {
	// Constraints (22)
	// Demand point i is covered at hour t on day d only if at least one site within reach operates
	forall(i in 1..M, d in 1..D, t in 0..T)
	  sum(j in c_w[i]) ww[j][d][t]-yw[i][d][t]>=0;
	
	// Constraints (23)  
	// A site that starts at hour t operates for R consecutive hours
	forall(j in 1..N, t in 0..T-R+1) 
	  forall(k in t..t+(R-1))
	    uw[j][k]-xw[j][t]>=0;
	
	// Constraints (17)
	// At most one start time per site
	forall(j in 1..N)  
	  sum(t in 0..T-R+1) xw[j][t]<=1;
	
	// Constraints (34)    
	// Total operating hours do not exceed those of the current system
	sum(j in 1..N, d in 1..D, t in 0..T) ww[j][d][t]<=QW;
	
	// Constraints (18)
	// Daily operating hours do not exceed R
	forall(j in 1..N)
	  sum(t in 0..T) uw[j][t] <= R;
	
	// Constraints (24)
	// A site operates only if a start time is selected
	forall(j in 1..N)
	  sum(t in 0..T) uw[j][t] <= R * sum(t in 0..T-R+1) xw[j][t];
	
	// Constraints (25)  
	// A site operates at hour t on day d only if hour t is in its daily schedule
	forall(j in 1..N, d in 1..D, t in 0..T)
	  ww[j][d][t] <= uw[j][t];

}

// Output
execute WriteToCSV {

//1. Daily schedule of each site (columns: hour 0 ... 23)
  var ofile = new IloOplOutputFile(
    "ScenarioA_FixNS_SelectedCC.csv"
  );

  ofile.write("ID");

    for (var t = 0; t <= T; t++) {
      ofile.write("," + t);
  }
  ofile.writeln(",Selected");

  for (var j = 1; j <= N; j++) {
    ofile.write(j);

	var selected = 0;   // 1 if the site has a daily schedule (i.e., is selected)

      for (var t = 0; t <= T; t++) {
      	var val = thisOplModel.uw[j][t];
        ofile.write("," + val);
      
      if (val == 1) {
          selected = 1;
        }
      }

    ofile.writeln("," + selected);
  }

  ofile.close();


//2. Hourly coverage of each demand point (columns: day-hour, e.g., 1-0 ... 6-23)
  var ofile = new IloOplOutputFile(
    "ScenarioA_FixNS_CoveredHML.csv"
  );

  ofile.write("ID");

  for (var d = 1; d <= D; d++) {
    for (var t = 0; t <= T; t++) {
      ofile.write("," + d + "-" + t);
    }
  }
  ofile.writeln(",Covered");

  for (var i = 1; i <= M; i++) {
    ofile.write(i);

	var covered = 0;   // 1 if the demand point is covered at least once in the planning period

    for (var d = 1; d <= D; d++) {
      for (var t = 0; t <= T; t++) {
      	var val = thisOplModel.yw[i][d][t];
        ofile.write("," + val);
      
      if (val == 1) {
          covered = 1;
        }
      }
    }

    ofile.writeln("," + covered);
  }

  ofile.close();

//3. Hourly operation of each site by day (columns: day-hour, e.g., 1-0 ... 6-23)
  var ofile = new IloOplOutputFile(
    "ScenarioA_FixNS_WeeklySchedule.csv"
  );

  ofile.write("ID");

  for (var d = 1; d <= D; d++) {
    for (var t = 0; t <= T; t++) {
      ofile.write("," + d + "-" + t);
    }
  }
  ofile.writeln(",Selected");

  for (var j = 1; j <= N; j++) {
    ofile.write(j);

	var selected = 0;   // 1 if the site operates at least once in the planning period

    for (var d = 1; d <= D; d++) {
      for (var t = 0; t <= T; t++) {
      	var val = thisOplModel.ww[j][d][t];
        ofile.write("," + val);
      
      if (val == 1) {
          selected = 1;
        }
      }
    }

    ofile.writeln("," + selected);
  }

  ofile.close();

}
