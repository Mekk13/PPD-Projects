#include <iostream>
#include <fstream>
#include <string>
#include <chrono>
#include "cuda_runtime.h"
#include "device_launch_parameters.h"

using namespace std; 

int* F;
int C[9];
int n,m;

string read_file(string path) {
	ifstream fin(path, ios::binary);
	if (!fin) {
		cout << "Cannot open " << path << endl;
		exit(1);
	}
	fin.seekg(0, ios::end);
	long long size = fin.tellg();
	fin.seekg(0, ios::beg);
	string content(size, ' ');
	fin.read(&content[0], size);
	return content;
}

int read_int(const string& content, long long& pos) {
	while (content[pos] == ' ' || content[pos] == '\n' || content[pos] == '\r') {
		pos++;
	}
	bool negative = false;
	if (content[pos] == '-') {
		negative = true;
		pos++;
	}
	int value = 0;
	while (pos < (long long)content.size() && content[pos] >= '0' && content[pos] <= '9') {
		value = value * 10 + (content[pos] - '0');
		pos++;
	}
	if (negative) {
		return -value;
	}
	return value;
}


bool compare_files(string path1, string path2) {
	string content1 = read_file(path1);
	string content2 = read_file(path2);
	return content1 == content2;
}


void read_input(string path) {
	string content = read_file(path);
	long long pos = 0;
	n = read_int(content, pos);
	m = read_int(content, pos);

	F = new int [n * m];

	for (int i = 0; i < n; i++)
		for (int j = 0; j < m; j++)
			F[i * m + j] = read_int(content, pos);

	read_int(content, pos);
	read_int(content, pos);
	for (int i = 0; i < 3; i++)
		for (int j = 0; j < 3; j++)
			C[i * 3 + j] = read_int(content, pos);
}

void write_output(string path) {
	string content = "";
	content.reserve((long long)n * m * 6);
	content += to_string(n) + " " + to_string(m) + "\n";
	for (int i = 0; i < n; i++) {
		for (int j = 0; j < m; j++) {
			content += to_string(F[i * m + j]);
			content += ' ';
		}
		content += '\n';
	}
	ofstream fout(path, ios::binary);
	fout.write(content.data(), content.size());
	fout.close();
}


/*

matrix - the matrix <3
saved_rows - the rows we copy so that we can work in-place without using the overwritten values
conv_matrix - the convolution matrix
n, m - the matrix size (rows/cols)
start - the first row of this chunk 
b - how many rows the chunk has 

*/

__global__ void convolve(int* matrix, int* saved_rows, int* conv_matrix, int n, int m, int start, int b){
    int idx  = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx >= b*m) return;

    int local_row = idx / m ; 
    int row = start + local_row ; 
    int col = idx % m ;

    int convolved_sum = 0 ; 
    for (int i = -1; i<= 1; i++){
        for (int j= -1; j<=1; j++){
            int n_row = row + i ; 
            int n_col = col + j ; 

            n_row = max(0, min(n_row, n-1));
            n_col = max(0, min(n_col, m-1));

            int saved_row = n_row - (start - 1);

            if (n_row <= start + b - 1)
                convolved_sum += conv_matrix[(i+1)*3 + (j+1)] * saved_rows[saved_row * m + n_col];
            else
                convolved_sum += conv_matrix[(i+1)*3 + (j+1)] * matrix[n_row * m + n_col];
        }
    }
    matrix[row * m + col] = convolved_sum;
}