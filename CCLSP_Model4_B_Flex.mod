/*********************************************
 * CCLSP-FlexOH (Model 4, Scenario B)
 * Cooling Center Location and Scheduling Problem with flexible operating hours
 * OPL / IBM ILOG CPLEX Optimization Studio 12.8
 *
 * Notation follows the manuscript. Hours are indexed 0..T, so T = 23 in the
 * data file corresponds to T = 24 hours per day in the manuscript.
 * Suffix "_w" denotes walking access.
 *********************************************/
int N=...; // Number of candidate sites (indexed 1..N)
int M=...; // Number of demand points (indexed 1..M); individuals experiencing homelessness in the case study
int D=...; // Number of days in the planning period
int T=...; // Last hour index of a day (hours are indexed 0..T)
int R=...; // Daily operating duration (R_j)
int P=...; // Number of sites to be selected (p)
int U=...; // Maximum number of operating days per site in the planning period
float q[0..T]=...; // Temporal heat-risk weight for hour t (q_t)
{int} c_w[1..M]; // Set of candidate sites within the coverage distance of demand point i (N_i)
float maxdist_w=...; // Coverage distance threshold (0.75 miles in the case study)

// Pairs of demand points and candidate sites with the distance between them
tuple DistPair{
	int HID; // Demand point ID
	int CID; // Candidate site ID
	float dist; // Distance between demand point and candidate site (miles)
};

// The demand point-candidate site pairs are stored in two Excel sheets and combined here
{DistPair} L1=...;  // Pairs from the first sheet
{DistPair} L2=...;  // Pairs from the second sheet
{DistPair} L;   // All pairs

execute CombineSets {
    for (var p in L1) L.add(p);
    for (var p in L2) L.add(p);
}

// Decision variables
dvar int xw[1..N][1..D][0..T-R+1] in 0..1; // x_jdt: 1 if site j starts operating at hour t on day d
dvar int yw[1..M][1..D][0..T] in 0..1; // y_idt: 1 if demand point i is covered at hour t on day d
dvar int uw[1..N][1..D][0..T] in 0..1; // u_jdt: 1 if site j operates at hour t on day d
dvar int zw[1..N][1..D] in 0..1; // z_jd: 1 if site j operates on day d
dvar int piw[1..N] in 0..1; // pi_j: 1 if site j is selected

execute PreProcessing {
    // Build the coverage sets N_i from the distance threshold
    for (var p in L) {
        if (p.dist <= maxdist_w) {
            c_w[p.HID].add(p.CID);
        }
    }
}

// Time limit
execute {
   cplex.tilim = 172800;		// 48 hours
}

// Objective: maximize heat-risk-weighted coverage
maximize 
	sum(i in 1..M, d in 1..D, t in 0..T) q[t]*yw[i][d][t];

subject to {
	// Constraints (7)
	// Demand point i is covered at hour t on day d only if at least one site within reach operates
	forall(i in 1..M, d in 1..D, t in 0..T)
	  sum(j in c_w[i]) uw[j][d][t]-yw[i][d][t]>=0;
	
	// Constraints (8)  
	// A site that starts at hour t operates for R consecutive hours
	forall(j in 1..N, d in 1..D, t in 0..T-R+1)
	  forall(k in t..t+(R-1))
	    uw[j][d][k]-xw[j][d][t]>=0;
	
	// Constraints (2)
	// At most one start time per site per day
	forall(j in 1..N, d in 1..D)  
	  sum(t in 0..T-R+1) xw[j][d][t]<=1;

	// Constraints (3)
	// Daily operating hours do not exceed R
	forall(j in 1..N, d in 1..D)
	  sum(t in 0..T) uw[j][d][t] <= R;

	// Constraints (9)
	// A site operates only if a start time is selected
	forall(j in 1..N, d in 1..D)
	  sum(t in 0..T) uw[j][d][t] <= R * sum(t in 0..T-R+1) xw[j][d][t];
	
	// Constraints (4)
	// Each site operates on at most U days in the planning period
	forall(j in 1..N)
	  sum(d in 1..D) zw[j][d] <= U;
	
	// Constraints (10)
	// A site operates at hour t on day d only if it operates on day d
	forall(j in 1..N, d in 1..D, t in 0..T)
	  uw[j][d][t] <= zw[j][d];
	
	// Constraints (11)
	// A site that operates on day d operates for at least one hour that day
	forall(j in 1..N, d in 1..D)
	  sum(t in 0..T) uw[j][d][t] >= zw[j][d];
	
	// Constraints (5)
	// At most P sites are selected
	sum(j in 1..N) piw[j] <= P;
	
	// Constraints (6)
	// A site operates on day d only if it is selected
	forall(j in 1..N, d in 1..D)
	  piw[j] >= zw[j][d];
} 

// Output
execute WriteToCSV {

//1. Hourly operation of each site (columns: day-hour, e.g., 1-0 ... 7-23)
  var ofile = new IloOplOutputFile(
    "ScenarioB_Flex_SelectedCC.csv"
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
      	var val = thisOplModel.uw[j][d][t];
        ofile.write("," + val);
      
      if (val == 1) {
          selected = 1;
        }
      }
    }

    ofile.writeln("," + selected);
  }

  ofile.close();


//2. Hourly coverage of each demand point (columns: day-hour)
  var ofile = new IloOplOutputFile(
    "ScenarioB_Flex_CoveredHML.csv"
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


//3. Operating days of each site
  var ofile=new IloOplOutputFile("ScenarioB_Flex_WeeklySchedule.csv");
  ofile.writeln("ID, Mon, Tue, Wed, Thu, Fri, Sat, Sun");
  for(var j=1;j<=N;j++){
  	var line = j;
  		
  		for(var d=1;d<=D;d++){
  			line = line + "," + thisOplModel.zw[j][d]; 
  }
  
  ofile.writeln(line)
}  
  ofile.close();

}
