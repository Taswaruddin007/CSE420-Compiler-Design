#include<bits/stdc++.h>
using namespace std;

class symbol_info
{
private:
    string name;
    string type;

    // Write necessary attributes to store what type of symbol it is (variable/array/function)
    string symbol_type;

    // Write necessary attributes to store the type/return type of the symbol (int/float/void/...)
    string return_type;

    // Write necessary attributes to store the parameters of a function
    vector<pair<string, string>> parameters;

    // Write necessary attributes to store the array size if the symbol is an array
    int array_size;
    string data_type; //new line


public:
    symbol_info(string name, string type)
    {
        this->name = name;
        this->type = type;
        this->symbol_type = "";
        this->return_type = "";
        this->array_size = 0;
        this->data_type = ""; //new 
    }
    string get_name()
    {
        return name;
    }
    string get_type()
    {
        return type;
    }
    void set_name(string name)
    {
        this->name = name;
    }
    void set_type(string type)
    {
        this->type = type;
    }
    // Write necessary functions to set and get the attributes
    
    void set_symbol_type(string symbol_type)
    {
        this->symbol_type = symbol_type;
    }
    string get_symbol_type()
    {
        return symbol_type;
    }

    void set_return_type(string return_type)
    {
        this->return_type = return_type;
    }
    string get_return_type()
    {
        return return_type;
    }

    void add_parameter(string param_name, string param_type)
    {
        parameters.push_back({param_name, param_type});
    }
    vector<pair<string, string>> get_parameters()
    {
        return parameters;
    }

    void set_array_size(int size)
    {
        this->array_size = size;
    }
    int get_array_size()
    {
        return array_size;
    }
    //new segment 
    void set_data_type(string data_type)
    {
        this->data_type = data_type;
    }
    string get_data_type()
    {
        return data_type;
    }
    //new segmented ended
    ~symbol_info()
    {
        // Write necessary code to deallocate memory, if necessary
        parameters.clear();
    }
};